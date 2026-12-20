# WorkFlow 논리 ERD

[속성 정의](logical-model.md) · [제약과 검증 사례](constraints.md) · [개념 ERD](conceptual-erd.md)

각 그림은 해당 영역의 모든 PK·FK·단일 UK를 표시한다. 다른 영역에서 가져온 부모는 이름만 나타낸다. 선의 이름은 자식 쪽 FK다. 실선은 FK가 자식의 PK이기도 한 식별 관계다. 부모 쪽 원은 FK가 선택임을, 자식 쪽 원은 자식이 없어도 됨을 뜻한다. 필수 1:1인 사원과 계정은 등록 트랜잭션에서 함께 생성한다. 복합 키와 업무 조건은 별도 제약 문서를 따른다.

## 1. 사원과 조직

```mermaid
erDiagram
    DEPARTMENT {
        int DEPARTMENT_ID PK
        int PARENT_ID FK
    }
    JOB_GRADE {
        int JOB_GRADE_ID PK
    }
    JOB_POSITION {
        int JOB_POSITION_ID PK
    }
    EMPLOYEE {
        int EMPLOYEE_ID PK
        string EMPLOYEE_NO UK
        int DEPARTMENT_ID FK
        int JOB_GRADE_ID FK
        int JOB_POSITION_ID FK
    }
    EMPLOYEE_NO_SEQUENCE {
        int HIRE_YEAR PK
    }
    EMPLOYEE_HISTORY {
        int HISTORY_ID PK
        int EMPLOYEE_ID FK
        int BEFORE_DEPARTMENT_ID FK
        int AFTER_DEPARTMENT_ID FK
        int BEFORE_JOB_GRADE_ID FK
        int AFTER_JOB_GRADE_ID FK
        int BEFORE_JOB_POSITION_ID FK
        int AFTER_JOB_POSITION_ID FK
        int CHANGED_BY FK
    }
    DEPARTMENT |o..o{ DEPARTMENT : "PARENT_ID"
    DEPARTMENT ||..o{ EMPLOYEE : "DEPARTMENT_ID"
    JOB_GRADE ||..o{ EMPLOYEE : "JOB_GRADE_ID"
    JOB_POSITION |o..o{ EMPLOYEE : "JOB_POSITION_ID"
    EMPLOYEE ||..o{ EMPLOYEE_HISTORY : "EMPLOYEE_ID"
    DEPARTMENT ||..o{ EMPLOYEE_HISTORY : "BEFORE_DEPARTMENT_ID"
    DEPARTMENT ||..o{ EMPLOYEE_HISTORY : "AFTER_DEPARTMENT_ID"
    JOB_GRADE ||..o{ EMPLOYEE_HISTORY : "BEFORE_JOB_GRADE_ID"
    JOB_GRADE ||..o{ EMPLOYEE_HISTORY : "AFTER_JOB_GRADE_ID"
    JOB_POSITION |o..o{ EMPLOYEE_HISTORY : "BEFORE_JOB_POSITION_ID"
    JOB_POSITION |o..o{ EMPLOYEE_HISTORY : "AFTER_JOB_POSITION_ID"
    EMPLOYEE ||..o{ EMPLOYEE_HISTORY : "CHANGED_BY"
```

## 2. 인증과 관리

```mermaid
erDiagram
    ACCOUNT {
        int ACCOUNT_ID PK
        int EMPLOYEE_ID UK, FK
        string EMAIL UK
    }
    AUTH_TOKEN {
        int TOKEN_ID PK
        int ACCOUNT_ID FK
        string TOKEN_HASH UK
    }
    LOGIN_HISTORY {
        int HISTORY_ID PK
        int ACCOUNT_ID FK
    }
    ADMIN_ACTION_HISTORY {
        int HISTORY_ID PK
        int ADMIN_ID FK
    }
    EMPLOYEE ||..|| ACCOUNT : "EMPLOYEE_ID"
    ACCOUNT ||..o{ AUTH_TOKEN : "ACCOUNT_ID"
    ACCOUNT |o..o{ LOGIN_HISTORY : "ACCOUNT_ID"
    EMPLOYEE ||..o{ ADMIN_ACTION_HISTORY : "ADMIN_ID"
```

## 3. 전자결재

```mermaid
erDiagram
    APPROVAL_DOCUMENT {
        int DOCUMENT_ID PK
        int AUTHOR_ID FK
        int SOURCE_DOCUMENT_ID FK
    }
    APPROVAL_STEP {
        int STEP_ID PK
        int DOCUMENT_ID FK
        int APPROVER_ID FK
    }
    APPROVAL_HISTORY {
        int HISTORY_ID PK
        int DOCUMENT_ID FK
        int STEP_ID FK
        int ACTOR_ID FK
        int OLD_APPROVER_ID FK
        int NEW_APPROVER_ID FK
    }
    EMPLOYEE ||..o{ APPROVAL_DOCUMENT : "AUTHOR_ID"
    APPROVAL_DOCUMENT |o..o{ APPROVAL_DOCUMENT : "SOURCE_DOCUMENT_ID"
    APPROVAL_DOCUMENT ||..o{ APPROVAL_STEP : "DOCUMENT_ID"
    EMPLOYEE ||..o{ APPROVAL_STEP : "APPROVER_ID"
    APPROVAL_DOCUMENT ||..o{ APPROVAL_HISTORY : "DOCUMENT_ID"
    APPROVAL_STEP |o..o{ APPROVAL_HISTORY : "STEP_ID"
    EMPLOYEE |o..o{ APPROVAL_HISTORY : "ACTOR_ID"
    EMPLOYEE |o..o{ APPROVAL_HISTORY : "OLD_APPROVER_ID"
    EMPLOYEE |o..o{ APPROVAL_HISTORY : "NEW_APPROVER_ID"
```

## 4. 문서 상세

```mermaid
erDiagram
    LEAVE_REQUEST {
        int DOCUMENT_ID PK, FK
    }
    LEAVE_CANCEL_REQUEST {
        int DOCUMENT_ID PK, FK
        int ORIGINAL_LEAVE_ID FK
    }
    WORK_REPORT {
        int DOCUMENT_ID PK, FK
    }
    EXPENSE_REPORT {
        int DOCUMENT_ID PK, FK
    }
    APPROVAL_DOCUMENT ||--o| LEAVE_REQUEST : "DOCUMENT_ID"
    APPROVAL_DOCUMENT ||--o| LEAVE_CANCEL_REQUEST : "DOCUMENT_ID"
    LEAVE_REQUEST |o..o{ LEAVE_CANCEL_REQUEST : "ORIGINAL_LEAVE_ID"
    APPROVAL_DOCUMENT ||--o| WORK_REPORT : "DOCUMENT_ID"
    APPROVAL_DOCUMENT ||--o| EXPENSE_REPORT : "DOCUMENT_ID"
```

## 5. 연차

```mermaid
erDiagram
    LEAVE_BALANCE {
        int LEAVE_BALANCE_ID PK
        int EMPLOYEE_ID FK
    }
    LEAVE_HISTORY {
        int HISTORY_ID PK
        int LEAVE_BALANCE_ID FK
        int DOCUMENT_ID FK
        int ORIGINAL_LEAVE_ID FK
        int ACTOR_ID FK
    }
    LEAVE_SLOT {
        int SLOT_ID PK
        int LEAVE_REQUEST_ID FK
        int EMPLOYEE_ID FK
    }
    EMPLOYEE ||..o{ LEAVE_BALANCE : "EMPLOYEE_ID"
    LEAVE_BALANCE ||..o{ LEAVE_HISTORY : "LEAVE_BALANCE_ID"
    APPROVAL_DOCUMENT |o..o{ LEAVE_HISTORY : "DOCUMENT_ID"
    LEAVE_REQUEST |o..o{ LEAVE_HISTORY : "ORIGINAL_LEAVE_ID"
    EMPLOYEE |o..o{ LEAVE_HISTORY : "ACTOR_ID"
    LEAVE_REQUEST ||..o{ LEAVE_SLOT : "LEAVE_REQUEST_ID"
    EMPLOYEE ||..o{ LEAVE_SLOT : "EMPLOYEE_ID"
```

## 6. 공지사항

```mermaid
erDiagram
    NOTICE {
        int NOTICE_ID PK
        int AUTHOR_ID FK
        int DEPARTMENT_ID FK
        int DELETED_BY FK
    }
    NOTICE_ATTACHMENT {
        int ATTACHMENT_ID PK
        int NOTICE_ID FK
        string STORED_FILE_NAME UK
        int DELETED_BY FK
    }
    EMPLOYEE ||..o{ NOTICE : "AUTHOR_ID"
    DEPARTMENT |o..o{ NOTICE : "DEPARTMENT_ID"
    EMPLOYEE |o..o{ NOTICE : "DELETED_BY"
    NOTICE ||..o{ NOTICE_ATTACHMENT : "NOTICE_ID"
    EMPLOYEE |o..o{ NOTICE_ATTACHMENT : "DELETED_BY"
```
