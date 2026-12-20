# WorkFlow 논리 데이터 모델

[설계 목차](README.md) · [논리 ERD](logical-erd.md) · [제약과 검증 사례](constraints.md) · [Issue #21](https://github.com/seok-dev/workflow/issues/21) · [정규화 검토](normalization.md)

22개 엔티티의 논리 설계 초안이다. 표에서 **필수**는 저장 시 항상 값이 있는 속성이다. **선택**에는 상신이나 반려처럼 특정 사건에서만 필수인 속성도 포함한다. PK는 기본키, FK는 참조키, UK는 단일 속성의 유일성이다. 복합·조건부 유일성은 [제약 문서](constraints.md)를 함께 적용한다. 자료형 길이, 실제 인덱스와 Oracle DDL은 물리 설계에서 결정한다.

예를 들어 사원의 직책은 선택 FK다. 사원 한 명은 직책이 없거나 하나이며 한 직책은 여러 사원에게 배정된다. 사원 목록에서 직책이 없는 행도 유지해야 한다.

## 1. 사원과 조직

### DEPARTMENT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DEPARTMENT_ID | 필수 | PK |
| PARENT_ID | 선택 | FK → DEPARTMENT.DEPARTMENT_ID |
| NAME | 필수 | — |
| IS_ACTIVE | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### JOB_GRADE

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| JOB_GRADE_ID | 필수 | PK |
| NAME | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### JOB_POSITION

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| JOB_POSITION_ID | 필수 | PK |
| NAME | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### EMPLOYEE

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| EMPLOYEE_ID | 필수 | PK |
| EMPLOYEE_NO | 필수 | UK |
| NAME | 필수 | — |
| DEPARTMENT_ID | 필수 | FK → DEPARTMENT.DEPARTMENT_ID |
| JOB_GRADE_ID | 필수 | FK → JOB_GRADE.JOB_GRADE_ID |
| JOB_POSITION_ID | 선택 | FK → JOB_POSITION.JOB_POSITION_ID |
| HIRE_DATE | 필수 | — |
| RETIREMENT_DATE | 선택 | — |
| EMPLOYMENT_STATUS | 필수 | — |
| PHONE | 선택 | — |
| PROFILE_IMAGE_PATH | 선택 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### EMPLOYEE_NO_SEQUENCE

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HIRE_YEAR | 필수 | PK |
| LAST_NUMBER | 필수 | — |

### EMPLOYEE_HISTORY

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HISTORY_ID | 필수 | PK |
| EMPLOYEE_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| BEFORE_DEPARTMENT_ID | 필수 | FK → DEPARTMENT.DEPARTMENT_ID |
| AFTER_DEPARTMENT_ID | 필수 | FK → DEPARTMENT.DEPARTMENT_ID |
| BEFORE_JOB_GRADE_ID | 필수 | FK → JOB_GRADE.JOB_GRADE_ID |
| AFTER_JOB_GRADE_ID | 필수 | FK → JOB_GRADE.JOB_GRADE_ID |
| BEFORE_JOB_POSITION_ID | 선택 | FK → JOB_POSITION.JOB_POSITION_ID |
| AFTER_JOB_POSITION_ID | 선택 | FK → JOB_POSITION.JOB_POSITION_ID |
| CHANGED_BY | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| CHANGED_AT | 필수 | — |


## 2. 인증과 관리

### ACCOUNT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| ACCOUNT_ID | 필수 | PK |
| EMPLOYEE_ID | 필수 | UK · FK → EMPLOYEE.EMPLOYEE_ID |
| EMAIL | 필수 | UK |
| PASSWORD_HASH | 선택 | — |
| ROLE | 필수 | — |
| ACCOUNT_STATUS | 필수 | — |
| FAILED_LOGIN_COUNT | 필수 | — |
| LOCKED_UNTIL | 선택 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### AUTH_TOKEN

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| TOKEN_ID | 필수 | PK |
| ACCOUNT_ID | 필수 | FK → ACCOUNT.ACCOUNT_ID |
| TOKEN_TYPE | 필수 | — |
| TOKEN_HASH | 필수 | UK |
| PENDING_EMAIL | 선택 | — |
| EXPIRES_AT | 필수 | — |
| USED_AT | 선택 | — |
| REVOKED_AT | 선택 | — |
| CREATED_AT | 필수 | — |

### LOGIN_HISTORY

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HISTORY_ID | 필수 | PK |
| ACCOUNT_ID | 선택 | FK → ACCOUNT.ACCOUNT_ID |
| LOGIN_RESULT | 필수 | — |
| FAILURE_REASON | 선택 | — |
| LOGIN_AT | 필수 | — |

### ADMIN_ACTION_HISTORY

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HISTORY_ID | 필수 | PK |
| ADMIN_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| ACTION_TYPE | 필수 | — |
| TARGET_TYPE | 필수 | — |
| TARGET_ID | 필수 | — |
| DESCRIPTION | 필수 | — |
| CREATED_AT | 필수 | — |


## 3. 전자결재

### APPROVAL_DOCUMENT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DOCUMENT_ID | 필수 | PK |
| AUTHOR_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| SOURCE_DOCUMENT_ID | 선택 | FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| DOCUMENT_TYPE | 필수 | — |
| TITLE | 선택 | — |
| CONTENT | 선택 | — |
| DOCUMENT_STATUS | 필수 | — |
| SUBMISSION_NO | 필수 | — |
| SUBMITTED_AT | 선택 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### APPROVAL_STEP

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| STEP_ID | 필수 | PK |
| DOCUMENT_ID | 필수 | FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| SUBMISSION_NO | 필수 | — |
| STEP_ORDER | 필수 | — |
| APPROVER_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| STEP_STATUS | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### APPROVAL_HISTORY

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HISTORY_ID | 필수 | PK |
| DOCUMENT_ID | 필수 | FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| SUBMISSION_NO | 필수 | — |
| STEP_ID | 선택 | FK → APPROVAL_STEP.STEP_ID |
| ACTOR_ID | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |
| ACTION_TYPE | 필수 | — |
| BEFORE_STATUS | 필수 | — |
| AFTER_STATUS | 필수 | — |
| ACTION_COMMENT | 선택 | — |
| OLD_APPROVER_ID | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |
| NEW_APPROVER_ID | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |
| CREATED_AT | 필수 | — |


## 4. 문서 상세

### LEAVE_REQUEST

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DOCUMENT_ID | 필수 | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| LEAVE_TYPE | 선택 | — |
| START_DATE | 선택 | — |
| END_DATE | 선택 | — |
| REQUESTED_DAYS | 선택 | — |
| CANCELLED_AT | 선택 | — |

### LEAVE_CANCEL_REQUEST

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DOCUMENT_ID | 필수 | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| ORIGINAL_LEAVE_ID | 선택 | FK → LEAVE_REQUEST.DOCUMENT_ID |

### WORK_REPORT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DOCUMENT_ID | 필수 | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| SUBJECT | 선택 | — |
| RESULT_TEXT | 선택 | — |

### EXPENSE_REPORT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| DOCUMENT_ID | 필수 | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| PURPOSE | 선택 | — |
| AMOUNT | 선택 | — |


## 5. 연차

### LEAVE_BALANCE

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| LEAVE_BALANCE_ID | 필수 | PK |
| EMPLOYEE_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| LEAVE_YEAR | 필수 | — |
| GRANTED_DAYS | 필수 | — |
| USED_DAYS | 필수 | — |
| RESERVED_DAYS | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |

### LEAVE_HISTORY

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| HISTORY_ID | 필수 | PK |
| LEAVE_BALANCE_ID | 필수 | FK → LEAVE_BALANCE.LEAVE_BALANCE_ID |
| DOCUMENT_ID | 선택 | FK → APPROVAL_DOCUMENT.DOCUMENT_ID |
| SUBMISSION_NO | 선택 | — |
| ORIGINAL_LEAVE_ID | 선택 | FK → LEAVE_REQUEST.DOCUMENT_ID |
| CHANGE_TYPE | 필수 | — |
| GRANTED_DELTA | 필수 | — |
| USED_DELTA | 필수 | — |
| RESERVED_DELTA | 필수 | — |
| ACTOR_ID | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |
| REASON | 선택 | — |
| ADJUSTMENT_KEY | 선택 | — |
| CREATED_AT | 필수 | — |

### LEAVE_SLOT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| SLOT_ID | 필수 | PK |
| LEAVE_REQUEST_ID | 필수 | FK → LEAVE_REQUEST.DOCUMENT_ID |
| EMPLOYEE_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| LEAVE_DATE | 필수 | — |
| TIME_SLOT | 필수 | — |


## 6. 공지사항

### NOTICE

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| NOTICE_ID | 필수 | PK |
| AUTHOR_ID | 필수 | FK → EMPLOYEE.EMPLOYEE_ID |
| TITLE | 필수 | — |
| CONTENT | 필수 | — |
| VISIBILITY | 필수 | — |
| DEPARTMENT_ID | 선택 | FK → DEPARTMENT.DEPARTMENT_ID |
| IS_PINNED | 필수 | — |
| CREATED_AT | 필수 | — |
| UPDATED_AT | 선택 | — |
| DELETED_AT | 선택 | — |
| DELETED_BY | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |

### NOTICE_ATTACHMENT

| 속성 | 필수 여부 | 키와 참조 대상 |
|---|---|---|
| ATTACHMENT_ID | 필수 | PK |
| NOTICE_ID | 필수 | FK → NOTICE.NOTICE_ID |
| ORIGINAL_FILE_NAME | 필수 | — |
| STORED_FILE_NAME | 필수 | UK |
| STORAGE_PATH | 필수 | — |
| FILE_SIZE | 필수 | — |
| CONTENT_TYPE | 필수 | — |
| CREATED_AT | 필수 | — |
| DELETED_AT | 선택 | — |
| DELETED_BY | 선택 | FK → EMPLOYEE.EMPLOYEE_ID |
