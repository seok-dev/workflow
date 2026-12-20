# Oracle 물리 설계 · 제약조건과 인덱스

[컬럼 정의서](physical-model.md) · [논리 제약](constraints.md) · [정규화 검토](normalization.md)

아래 SQL은 핵심 제약의 설계 예시다. 테이블을 생성한 뒤 실행하는 전체 마이그레이션과 Oracle 검증은 별도 작업이다. [Oracle 제약조건](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/constraint.html)과 [인덱스](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/CREATE-INDEX.html)를 참고한다.

## 1. 키와 참조

컬럼 정의서의 PK와 단일 UK를 먼저 만들고 복합 UK를 추가한 뒤 FK를 생성한다. 기본 삭제 정책은 참조 중인 부모 삭제 제한이다. 퇴사·비활성화·공지 삭제로 업무 이력이 연쇄 삭제되면 안 된다.

| 테이블 | 추가 유일성 | 목적 |
|---|---|---|
| DEPARTMENT | (NVL(PARENT_ID, 0), NAME) 함수 기반 유일 인덱스 | 양수 ID만 허용하고 0은 루트 그룹으로 예약한다. 루트끼리도 동명 등록을 거부한다. |
| APPROVAL_STEP | (DOCUMENT_ID, SUBMISSION_NO, STEP_ORDER) | 회차별 순서 중복 방지 |
| APPROVAL_STEP | (DOCUMENT_ID, SUBMISSION_NO, APPROVER_ID) | 회차별 동일 사원 중복 방지 |
| LEAVE_BALANCE | (EMPLOYEE_ID, LEAVE_YEAR) | 연차 현황 잠금 대상 확정 |
| LEAVE_SLOT | (EMPLOYEE_ID, LEAVE_DATE, TIME_SLOT) | 사원의 같은 날짜·시간대 중복 방지 |
| LEAVE_HISTORY | ADJUSTMENT_KEY | 관리자 요청 식별자 재사용 방지. 관리자 조정에만 필수다. |

복합 외래키 두 건을 적용하기로 확정했다. 아래 SQL은 Oracle에서 실행 검증할 예시다.

### 점유 사원과 작성자의 일치

일반 신청서 FK는 휴가 유형을 검증하고 다음 복합 FK는 작성자가 같은지 확인한다. 부모 PK에 포함된 열이라도 복합 참조 대상의 조합은 별도 UK로 선언한다.

```sql
ALTER TABLE APPROVAL_DOCUMENT ADD CONSTRAINT UK_DOC_AUTHOR
    UNIQUE (DOCUMENT_ID, AUTHOR_ID);
ALTER TABLE LEAVE_SLOT ADD CONSTRAINT FK_SLOT_DOC_AUTHOR
    FOREIGN KEY (LEAVE_REQUEST_ID, EMPLOYEE_ID)
    REFERENCES APPROVAL_DOCUMENT (DOCUMENT_ID, AUTHOR_ID);
```

### 결재 이력과 상신 회차의 일치

단계 없는 사건도 문서 FK로 검증한다. 단계가 있는 사건에는 아래 복합 FK를 적용한다. 이 경우 논리 모델의 STEP_ID 단독 참조는 복합 FK가 대신하므로 별도 단일 FK를 중복 생성하지 않는다.

```sql
ALTER TABLE APPROVAL_STEP ADD CONSTRAINT UK_STEP_DOC_ROUND
    UNIQUE (STEP_ID, DOCUMENT_ID, SUBMISSION_NO);
ALTER TABLE APPROVAL_HISTORY ADD CONSTRAINT FK_HISTORY_STEP_ROUND
    FOREIGN KEY (STEP_ID, DOCUMENT_ID, SUBMISSION_NO)
    REFERENCES APPROVAL_STEP (STEP_ID, DOCUMENT_ID, SUBMISSION_NO);
```

## 2. 특정 상태에서만 유일해야 하는 값

가정한 코드명은 PENDING, RESTORE다. 물리 구현에서는 Java Enum과 같은 코드를 쓴다. 조건을 만족하지 않으면 인덱스 표현식 전체가 NULL이 되도록 한다.

```sql
CREATE UNIQUE INDEX UK_STEP_PENDING ON APPROVAL_STEP (
    CASE WHEN STEP_STATUS = 'PENDING' THEN DOCUMENT_ID END,
    CASE WHEN STEP_STATUS = 'PENDING' THEN SUBMISSION_NO END
);

CREATE UNIQUE INDEX UK_LEAVE_EVENT ON LEAVE_HISTORY (
    CASE WHEN DOCUMENT_ID IS NOT NULL THEN DOCUMENT_ID END,
    CASE WHEN DOCUMENT_ID IS NOT NULL THEN SUBMISSION_NO END,
    CASE WHEN DOCUMENT_ID IS NOT NULL THEN CHANGE_TYPE END
);

CREATE UNIQUE INDEX UK_LEAVE_RESTORE ON LEAVE_HISTORY (
    CASE WHEN CHANGE_TYPE = 'RESTORE' THEN ORIGINAL_LEAVE_ID END
);
```

- 단계 인덱스는 같은 회차에 대기 단계가 최대 하나임을 보장한다. 진행 중인 문서에 실제로 한 단계가 있는지, 이전 회차가 종료됐는지는 트랜잭션에서 검사한다. 현재 단계를 먼저 종료하고 다음 단계를 활성화한다.
- 문서 사건은 DOCUMENT_ID와 SUBMISSION_NO가 모두 필수다. 관리자 부여·정정은 둘 다 NULL이고 별도 ADJUSTMENT_KEY를 갖는다. 한 회차의 같은 유형이 반복될 수 있는 정책이 추가되면 이벤트 키를 다시 검토한다.
- RESTORE는 ORIGINAL_LEAVE_ID와 취소 문서 ID가 필수다. 원본 ID가 없으면 조건부 인덱스를 우회하므로 NOT NULL에 해당하는 조건을 CHECK로 함께 강제한다. 실제 원본과의 일치도 검사한다.
- 진행 중인 취소인지 여부는 공통 문서에 있고 원본 ID는 상세에 있다. 원본을 잠근 뒤 진행 건과 취소 완료 여부를 다시 검사한다. 취소 상세의 원본 ID에 단순 UK를 두면 반려 후 재시도도 막힌다.

## 3. 행 단위 검증과 업무 검증

다음 플래그에는 컬럼 정의서의 NOT NULL도 적용한다.

```sql
ALTER TABLE DEPARTMENT ADD CONSTRAINT CK_DEPT_ACTIVE CHECK (IS_ACTIVE IN ('Y', 'N'));
ALTER TABLE NOTICE ADD CONSTRAINT CK_NOTICE_PINNED CHECK (IS_PINNED IN ('Y', 'N'));
```

CHECK 식이 NULL 때문에 미확정이 되지 않도록 필수값은 NOT NULL로, 조건부 필수값은 IS NOT NULL로 함께 검사한다.

| 영역 | DB 제약 후보 | 서비스와 트랜잭션 검증 |
|---|---|---|
| 부서·사원 | 양수 ID, 자기 참조 금지, 사번 숫자 8자리, LAST_NUMBER 0~9999, 날짜 = TRUNC(날짜) | 자손 아래 이동 금지, 재직자는 활성 부서, 첫 발급 충돌 재시도, 퇴사 시 세션 종료 |
| 계정·토큰 | ROLE은 EMPLOYEE 또는 ADMIN, 실패 수 0 이상, EMAIL_CHANGE에서만 PENDING_EMAIL 필수, 사용·무효화 시각 동시 설정 금지 | 이메일 정규화 기준 통일, 초기 비밀번호 설정 전 차단, 발급 목적·기한 확인, 이전 요청 무효화 |
| 로그인·관리 이력 | 성공은 계정 필수, 실패는 사유 필수 | 미등록 이메일 원문을 남기지 않고 관리자 대상 유형별 실제 키 검증 |
| 문서·단계 | 문서 회차 0 이상, 단계 회차 1 이상, 순서 1~5, 상태는 논리 제약의 코드 목록 | 상신 상세 정확히 한 건, 담당자 자격, 연속 순서, 현재 단계·기한, 문서 상태 전이 |
| 처리 이력 | 반려 사유는 공백 외 문자 필수, 교체는 서로 다른 전후 담당자 필수 | 이전 단계 담당자의 열람·처리 자격 제거, 시스템 만료 주체 구분 |
| 휴가·잔액 | AM 또는 PM, 영시 날짜, 신청 시작 ≤ 종료, 동일 연도, 확정 일수 양수, 수량은 0.5 배수 | 신청 시 주말 제외 재계산, 잔액 행 잠금, 슬롯 생성, 원본 승인·복구 상태 확인 |
| 보고·지출 | 입력한 금액은 양수 | 초안에는 상세 누락 허용, 상신 시 필수값 검증 |
| 공지·첨부 | ALL과 부서 NULL 또는 DEPARTMENT와 부서 필수, Y/N 플래그, 삭제 시각·처리자 쌍, 크기 음수 금지 | 조회 시 직접 소속 검사, 공지 잠금 후 활성 파일 수·총량 재검사, 파일 형식·크기 확인과 삭제 재시도 |

```sql
ALTER TABLE LEAVE_BALANCE ADD CONSTRAINT CK_BALANCE_DAYS CHECK (
    GRANTED_DAYS >= USED_DAYS + RESERVED_DAYS
    AND USED_DAYS >= 0 AND RESERVED_DAYS >= 0
    AND MOD(GRANTED_DAYS, 0.5) = 0
    AND MOD(USED_DAYS, 0.5) = 0
    AND MOD(RESERVED_DAYS, 0.5) = 0
);
ALTER TABLE LEAVE_HISTORY ADD CONSTRAINT CK_RESTORE_SOURCE CHECK (
    CHANGE_TYPE <> 'RESTORE'
    OR (ORIGINAL_LEAVE_ID IS NOT NULL AND DOCUMENT_ID IS NOT NULL
        AND SUBMISSION_NO IS NOT NULL)
);
ALTER TABLE APPROVAL_HISTORY ADD CONSTRAINT CK_REJECT_REASON CHECK (
    ACTION_TYPE <> 'REJECT'
    OR (ACTION_COMMENT IS NOT NULL AND REGEXP_LIKE(ACTION_COMMENT, '[^[:space:]]'))
);
```

입력 숫자는 NUMBER의 정해진 소수 자릿수로 반올림되기 전에 Java에서도 단위를 검증한다. 음수 증감량은 허용하되 현황은 음수가 될 수 없다.

## 4. 조회용 인덱스 후보

[인덱스 설계와 검증 계획](index-design.md)에서 후보별 SQL과 실험 순서를 확인한다.

PK·UK의 선두 열을 재사용할 수 있는지 먼저 확인한다. 아래는 성능 검증 전 후보이며 일괄 생성 목록이 아니다.

| 조회 | 테이블과 선두 열 순서 | 확인할 점 |
|---|---|---|
| 부서 재직자 | EMPLOYEE (DEPARTMENT_ID, EMPLOYMENT_STATUS, EMPLOYEE_ID) | 부서 범위와 사번·이름 검색의 실제 정렬 비교 |
| 결재 대기함 | APPROVAL_STEP (APPROVER_ID, STEP_STATUS, DOCUMENT_ID, SUBMISSION_NO) | 담당자부터 좁힌 뒤 문서의 현재 회차와 조인 |
| 내 문서함 | APPROVAL_DOCUMENT (AUTHOR_ID, CREATED_AT DESC, DOCUMENT_ID DESC) | 상태 필터 없는 최신순과 상태 필터가 있는 경우 비교 |
| 처리 이력 | APPROVAL_HISTORY (DOCUMENT_ID, SUBMISSION_NO, CREATED_AT, HISTORY_ID) | 동일 시각 순서 재현 |
| 원본별 취소 조회 | LEAVE_CANCEL_REQUEST (ORIGINAL_LEAVE_ID, DOCUMENT_ID) | 공통 문서 상태와 조인 |
| 예약 해제 | LEAVE_SLOT (LEAVE_REQUEST_ID, EMPLOYEE_ID) | 기존 시간대 UK와 다른 접근 경로 |
| 연차 이력 | LEAVE_HISTORY (LEAVE_BALANCE_ID, CREATED_AT, HISTORY_ID) | 사원·연도별 증감 대조 |
| 공지 목록 | NOTICE (VISIBILITY, DEPARTMENT_ID, IS_PINNED DESC, CREATED_AT DESC, NOTICE_ID DESC) | 전체·부서 통합 정렬과 삭제 필터 비용을 측정한다. 본문 부분 검색에는 별도 검토가 필요하다. |
| 활성 첨부 | NOTICE_ATTACHMENT (NOTICE_ID, DELETED_AT) | 공지별 활성 파일 수와 총량 검사 |

물리 구현 시 FK 인덱스 누락과 중복을 별도로 점검한다. 문서 10만 건에서 실행 계획과 실제 읽기량을 비교한다. 동시 사용자 50명 기준 조회 p95 1초, 결재 p95 2초는 검증 목표다.
