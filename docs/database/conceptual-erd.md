# WorkFlow 개념 ERD

[엔티티 정의서](README.md) · [정합성 검토](review.md)

각 그림은 같은 모델의 일부다. 같은 이름은 같은 엔티티를 뜻한다. 실선은 식별 관계, 점선은 비식별 관계를 나타낸다. 기호는 연결된 상대 한 건을 기준으로 읽는다. `||`는 정확히 하나, `o|` 또는 `|o`는 0~1개, `o{`는 0개 이상이다. 아래 관계는 논리 설계를 위한 초안이다.

## 1. 사원과 로그인

```mermaid
erDiagram
    DEPARTMENT |o..o{ DEPARTMENT : "상위 부서"
    DEPARTMENT ||..o{ EMPLOYEE : "소속"
    JOB_GRADE ||..o{ EMPLOYEE : "직급"
    JOB_POSITION |o..o{ EMPLOYEE : "직책 선택"
    EMPLOYEE ||..|| ACCOUNT : "보유"
    EMPLOYEE ||..o{ EMPLOYEE_HISTORY : "인사 발령 대상"
    ACCOUNT ||..o{ AUTH_TOKEN : "발급 대상"
    ACCOUNT |o..o{ LOGIN_HISTORY : "식별된 계정"
    EMPLOYEE ||..o{ ADMIN_ACTION_HISTORY : "관리 작업 수행"
```

- 재직자는 활성 부서 하나에 속한다. 퇴사 후 마지막 소속을 보존하는 안을 표시했다. 무직책 사원과 미등록 이메일의 실패 이력을 허용한다.
- EMPLOYEE_NO_SEQUENCE는 입사 연도별로 번호를 발급하는 독립 카운터다. 사원 행에 대한 직접 FK가 없어 연결선에서 제외했다.
- 이력의 처리자, 인사 발령 전후 참조 등 보조 관계는 [논리 ERD](logical-erd.md)에서 확인한다.

## 2. 문서와 결재선

```mermaid
erDiagram
    EMPLOYEE ||..o{ APPROVAL_DOCUMENT : "작성"
    APPROVAL_DOCUMENT |o..o{ APPROVAL_DOCUMENT : "반려 원본에서 복사"
    APPROVAL_DOCUMENT ||..o{ APPROVAL_STEP : "회차별 결재 순서"
    EMPLOYEE ||..o{ APPROVAL_STEP : "단계 담당"
    APPROVAL_DOCUMENT ||..o{ APPROVAL_HISTORY : "처리 기록"
    APPROVAL_STEP |o..o{ APPROVAL_HISTORY : "관련 단계"
    APPROVAL_DOCUMENT ||--o| LEAVE_REQUEST : "휴가"
    APPROVAL_DOCUMENT ||--o| LEAVE_CANCEL_REQUEST : "휴가 취소"
    APPROVAL_DOCUMENT ||--o| WORK_REPORT : "업무 보고"
    APPROVAL_DOCUMENT ||--o| EXPENSE_REPORT : "지출 결의"
```

각 상세 유형은 문서 한 건당 최대 한 행이다. 상신 시 네 유형 중 정확히 하나만 존재한다. 단계 수는 문서 전체가 아닌 **상신 회차별** 1~5개다. 임시 저장 문서는 결재선 없이도 존재한다. 회수 후 2회차를 시작하면 1회차 단계는 처리할 수 없다.

## 3. 휴가 신청과 연차 변동

```mermaid
erDiagram
    EMPLOYEE ||..o{ LEAVE_BALANCE : "연도별 부여"
    LEAVE_BALANCE ||..o{ LEAVE_HISTORY : "변동"
    APPROVAL_DOCUMENT |o..o{ LEAVE_HISTORY : "변동 근거"
    EMPLOYEE ||..o{ LEAVE_SLOT : "날짜와 오전 또는 오후 점유"
    LEAVE_REQUEST ||..o{ LEAVE_SLOT : "점유 원인"
    LEAVE_REQUEST |o..o{ LEAVE_CANCEL_REQUEST : "취소 대상 원본"
```

취소 문서가 초안이면 원본을 아직 선택하지 않았을 수 있다. 상신 시 원본은 필수다. 취소가 반려된 뒤 새로 신청할 수 있어 한 원본에 취소 요청 이력이 여러 건 생긴다. 진행 중인 취소는 최대 한 건이며 복구는 한 번만 허용한다. 취소 상신은 원본 점유를 해제하지 않는다.

## 4. 공지 공개 범위와 첨부

```mermaid
erDiagram
    EMPLOYEE ||..o{ NOTICE : "관리자가 작성"
    DEPARTMENT |o..o{ NOTICE : "직접 소속 대상"
    NOTICE ||..o{ NOTICE_ATTACHMENT : "첨부"
```

전체 공개는 대상 부서가 없고 부서 공개는 한 곳이다. 비활성화된 부서와의 기존 연결은 보존한다. 삭제된 파일 이력까지 포함하면 다섯 행을 넘을 수 있어 활성 파일만 따로 센다.
