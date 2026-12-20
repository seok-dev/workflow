# WorkFlow 인덱스 설계와 검증 계획

[Issue #21](https://github.com/seok-dev/workflow/issues/21) · [컬럼 정의서](physical-model.md) · [제약조건](physical-rules.md) · [결재함 명세](../functional-spec/approval.md) · [대시보드 명세](../functional-spec/dashboard.md)

## 확정한 운영·실험 기준

1. 결재 대기함, 내 문서함, 처리 이력 순으로 조회용 후보를 하나씩 검증한다. 필수 제약은 유지한다.
2. 내 문서함은 AUTHOR_ID, CREATED_AT DESC, DOCUMENT_ID DESC 순으로 시작한다.
3. 상태 단독 인덱스는 상태별 분포와 조회 비용을 측정하기 전까지 보류한다.
4. 화면의 페이지 번호 이동에는 OFFSET 방식을 쓴다. 1부터 시작하는 페이지 번호와 허용된 페이지 크기를 검증하고 offset = (페이지 번호 − 1) × 페이지 크기로 계산한다. 정렬 마지막에 고유 ID를 두며 페이지 간 데이터 변경 시 결과가 이동할 수 있다. 깊은 페이지의 비용이 크면 커서 방식을 별도 비교한다.
5. 결과의 정확성, 실행 계획·실제 읽기량·쓰기 비용과 API p95를 함께 측정한다. 아직 Oracle에서 측정하지 않았다.

## 1. 어떤 순서로 비교할까?

문서 10만 건을 기준으로 결재 대기함, 내 문서함, 결재 이력부터 비교한다. 다음 9개는 **측정 후보**다. 물리 제약을 지원하는 PK·UK·조건부 유일 인덱스는 기준선에도 유지한다. 조회용 인덱스는 검색 범위와 읽기량 감소가 등록·변경 비용에 비해 충분한지 확인하고 채택한다.

| 우선순위 | 후보 이름 | 접근 경로 | 비교 기준 |
|---|---|---|---|
| 1 | IDX_STEP_INBOX | 담당자와 단계 상태로 필터 후 문서·회차 조인 | 대기 건이 적은 사원과 많은 사원 모두 비교한다. 문서 상신 시각 정렬은 별도다. |
| 1 | IDX_DOC_AUTHOR_CREATED | 작성자별 전체 문서를 최신순으로 조회 | 상태 필터가 없는 기본 목록과 드문 상태를 구분한다. |
| 1 | IDX_HISTORY_DOC_ROUND | 문서·회차별 처리 이력을 시간순 조회 | 기존 단계 선두 복합 참조와 문서 선두 조회를 구분한다. |
| 2 | IDX_CANCEL_ORIGINAL | 승인 원본별 취소 요청 탐색 | 공통 문서에 있는 진행 상태까지 조인한다. 원본별 재시도는 허용한다. |
| 2 | IDX_SLOT_REQUEST | 회수·만료·복구 시 해당 신청의 점유 행 찾기 | 사원·날짜·시간대 UK의 선두 열로 찾을 수 없는 경로다. |
| 2 | IDX_LEAVE_BALANCE_LOG | 사원·연도 잔액 ID별 증감 내역 조회 | 시각이 같은 행은 이력 ID로 순서를 정한다. |
| 3 | IDX_EMP_DEPT_STATUS | 부서 내 재직자 조회 | 조직 전체를 읽는 경우와 소규모 부서의 차이를 측정한다. |
| 3 | IDX_NOTICE_SCOPE | 전체 또는 소속 부서 공지 정렬 | 공개 범위 두 집합의 통합 정렬과 삭제 필터, 본문 검색은 별도 비용이다. |
| 3 | IDX_ATTACH_NOTICE | 공지별 활성 파일 합계와 목록 | 삭제 이력을 포함한 행 수가 적다면 효과가 작을 수 있다. |

### 실험용 DDL

빈 실험 스키마에 테이블과 필수 제약을 먼저 만든다. 같은 데이터에서 후보를 하나씩 적용한다. 아래 블록은 배포 스크립트가 아니다.

```sql
CREATE INDEX IDX_STEP_INBOX ON APPROVAL_STEP
    (APPROVER_ID, STEP_STATUS, DOCUMENT_ID, SUBMISSION_NO);
CREATE INDEX IDX_DOC_AUTHOR_CREATED ON APPROVAL_DOCUMENT
    (AUTHOR_ID, CREATED_AT DESC, DOCUMENT_ID DESC);
CREATE INDEX IDX_HISTORY_DOC_ROUND ON APPROVAL_HISTORY
    (DOCUMENT_ID, SUBMISSION_NO, CREATED_AT, HISTORY_ID);
CREATE INDEX IDX_CANCEL_ORIGINAL ON LEAVE_CANCEL_REQUEST
    (ORIGINAL_LEAVE_ID, DOCUMENT_ID);
CREATE INDEX IDX_SLOT_REQUEST ON LEAVE_SLOT
    (LEAVE_REQUEST_ID, EMPLOYEE_ID);
CREATE INDEX IDX_LEAVE_BALANCE_LOG ON LEAVE_HISTORY
    (LEAVE_BALANCE_ID, CREATED_AT, HISTORY_ID);
CREATE INDEX IDX_EMP_DEPT_STATUS ON EMPLOYEE
    (DEPARTMENT_ID, EMPLOYMENT_STATUS, EMPLOYEE_ID);
CREATE INDEX IDX_NOTICE_SCOPE ON NOTICE
    (VISIBILITY, DEPARTMENT_ID, IS_PINNED DESC, CREATED_AT DESC, NOTICE_ID DESC);
CREATE INDEX IDX_ATTACH_NOTICE ON NOTICE_ATTACHMENT
    (NOTICE_ID, DELETED_AT);
```

## 2. 실제 조회 모양과 인덱스 순서

아래 Oracle SQL은 읽기 경로를 비교하는 예시다. 화면당 20건과 결재함의 정렬 기준은 실험용이다. 서버가 인증된 사원 ID를 바인딩한다. 상세 화면은 열람 권한을 별도로 확인한다.

### 결재 대기함과 대시보드 대기 건수

```sql
SELECT /*+ gather_plan_statistics */ d.DOCUMENT_ID, d.TITLE,
       d.DOCUMENT_STATUS, d.SUBMITTED_AT, s.STEP_ORDER
FROM APPROVAL_STEP s
JOIN APPROVAL_DOCUMENT d
  ON d.DOCUMENT_ID = s.DOCUMENT_ID
 AND d.SUBMISSION_NO = s.SUBMISSION_NO
WHERE s.APPROVER_ID = :employee_id
  AND s.STEP_STATUS = 'PENDING'
  AND d.DOCUMENT_STATUS IN ('PENDING', 'IN_PROGRESS')
ORDER BY d.SUBMITTED_AT DESC, d.DOCUMENT_ID DESC
OFFSET :offset_rows ROWS FETCH NEXT 20 ROWS ONLY;
```

기존 결재자 중복 방지 UK는 문서 ID, 회차, 결재자 순이다. 특정 문서 안의 담당자 검증에는 적합하지만 대기함은 문서 ID를 모르는 상태에서 시작한다. 담당자를 선두에 두면 한 사원의 단계로 범위를 좁힐 수 있다. 두 번째 열은 대기 상태를 구분한다. 두 열 모두 동등 조건이라 순서의 우열은 담당자만 지정하는 조회 등 재사용 패턴도 함께 비교한다.

마지막 두 열은 현재 회차 조인에 쓴다. 상신 시각은 다른 테이블에 있어 이 인덱스만으로 정렬 제거를 기대하지 않는다. 대시보드 건수는 같은 조인과 조건에서 정렬·행 제한을 제거하고 COUNT(*)를 사용한다. 회차별 대기 단계 최대 한 건이라는 제약이 전제다.

### 내 문서함과 상태 필터

```sql
SELECT /*+ gather_plan_statistics */ d.DOCUMENT_ID, d.TITLE,
       d.DOCUMENT_STATUS, d.CREATED_AT
FROM APPROVAL_DOCUMENT d
WHERE d.AUTHOR_ID = :employee_id
ORDER BY d.CREATED_AT DESC, d.DOCUMENT_ID DESC
OFFSET :offset_rows ROWS FETCH NEXT 20 ROWS ONLY;
```

동일 작성자의 문서를 생성 시각과 ID로 정렬하면 같은 시각의 행도 순서가 고정된다. 상태 선택 시에만 WHERE에 DOCUMENT_STATUS 조건을 추가한다. 동적 SQL에서 값은 바인딩한다. 작성자 다음에 상태를 넣는 대안은 특정 상태 검색에는 유리할 수 있지만 전체 목록이 상태별로 나뉘므로 전역 시간순 정렬을 다시 할 수 있다. 두 인덱스를 동시에 추가하기 전에 상태별 데이터 분포와 호출 빈도를 비교한다.

완료함은 작성자 또는 실제 결재 참여자를 포함한다. 작성자 인덱스만으로 전체 조건을 충족할 수 없다. 참여 여부는 승인된 문서의 해당 회차 처리 단계에 대한 EXISTS로 검사하는 안과 작성자·참여자 문서 ID를 UNION으로 합치는 안을 비교한다. 종전 미처리 담당자의 교체 이력만으로 참여를 인정하지 않는다.

### 문서별 처리 이력

```sql
SELECT /*+ gather_plan_statistics */ h.HISTORY_ID, h.ACTION_TYPE,
       h.ACTOR_ID, h.CREATED_AT
FROM APPROVAL_HISTORY h
WHERE h.DOCUMENT_ID = :document_id
  AND h.SUBMISSION_NO = :submission_no
ORDER BY h.CREATED_AT, h.HISTORY_ID;
```

모든 회차를 함께 보여 줄 때는 회차 필터를 빼고 회차, 생성 시각, 이력 ID 순으로 정렬한다. 문서가 같은 회차에서 여러 번 교체된 경우도 누락 없이 확인한다.

## 3. 중복 인덱스와 잠금 검토

- 이메일, 사번, 사원별 계정, 연차의 사원·연도, 휴가 슬롯의 사원·날짜·시간대는 PK·UK 지원 인덱스의 실제 구성을 확인하고 동일 열 순서로 다시 만들지 않는다.
- 결재 대기 단계의 조건부 유일 인덱스는 문서·회차별 대기 건수 제한용이다. 담당자별 대기함 인덱스와 목적이 다르다.
- 부모의 복합 UK가 자식 FK 검색 비용까지 해결하지는 않는다. 슬롯의 신청·사원은 IDX_SLOT_REQUEST로 커버할 수 있다. 이력의 단계·문서·회차 FK는 문서 선두 이력 인덱스와 구분한다. 부모 삭제·키 변경 빈도, 잠금 대기와 자식 조회를 보고 추가 여부를 판단한다.
- 관리자 통계는 고유한 문서 행을 기준으로 집계한다. 전체 상태 집계에 상태 단독 인덱스를 무조건 추가하지 않는다. 공지 제목·본문 부분 검색과 본문 CLOB 검색은 정렬 인덱스와 분리해서 측정한다.

## 4. 재현 가능한 검증 절차

1. 시험 DB에 문서 10만 건과 유효한 단계·회차·이력 데이터를 생성한다. 결재자 1~5명, 재상신, 동일 시각, 교체 이력을 포함한다. 데이터 생성 시드와 상태별 건수, 사용자별 대기 건수 분포를 보관한다.
2. 필수 제약만 있는 상태에서 통계를 수집한다. 같은 데이터와 바인드 값으로 대기 건수가 0건·소수·다수인 사용자를 나누고 첫 페이지와 뒤쪽 페이지를 비교한다.
3. 위 SELECT를 끝까지 가져온 직후 같은 세션에서 아래 호출로 실제 실행 통계를 확인한다. 실행 클라이언트가 중간에 다른 SQL을 실행한다면 대상 SQL_ID와 자식 커서 번호를 지정한다. 조회 권한과 통계 수집 여부를 먼저 확인한다.

```sql
SELECT *
FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
```

4. 후보 하나를 추가한 뒤 통계를 갱신하고 같은 조건으로 반복한다. 결과 ID·순서·건수가 같아야 한다. 예상 행 수와 실제 행 수, Buffers, 정렬 단계, 경과 시간, 승인·상신 쓰기 비용을 기록한다.
5. 워밍업 후 동일한 요청 조합으로 동시 사용자 50명 부하를 반복한다. API별 p95는 전체 요청의 응답 시간 분포에서 계산한다. 실행 계획 한 번의 시간은 API p95가 아니다. 목표는 일반 조회 1초, 결재 처리 2초 이내다.

| 조회 또는 변경 | 기준선 Buffers | 적용 후 Buffers | 기준선 p95 | 적용 후 p95 | 판정 |
|---|---|---|---|---|---|
| 결재 대기함 | — | — | — | — | 미측정 |
| 내 문서함 | — | — | — | — | 미측정 |
| 처리 이력 | — | — | — | — | 미측정 |
| 상신·승인 | — | — | — | — | 미측정 |

참고 자료는 [Oracle 복합 인덱스](https://docs.oracle.com/en/database/oracle/oracle-database/19/cncpt/indexes-and-index-organized-tables.html)와 [DBMS_XPLAN](https://docs.oracle.com/en/database/oracle/oracle-database/19/arpls/DBMS_XPLAN.html)이다.
