# Oracle 물리 설계 · 컬럼 정의서

[설계 목차](README.md) · [논리 모델](logical-model.md) · [제약조건과 인덱스](physical-rules.md) · [Issue #21](https://github.com/seok-dev/workflow/issues/21)

## 확정한 물리 설계 기준

| 항목 | 적용 기준 |
|---|---|
| 문자열 | 한글 입력은 CHAR 길이, 사번·영문 코드는 BYTE 길이로 구분한다. |
| 날짜와 일시 | 업무 날짜는 DATE에 자정으로 저장하고 처리 시각은 TIMESTAMP(6)으로 기록한다. |
| 본문 | 결재 본문, 업무 보고 결과, 공지 본문은 CLOB이다. 목록에서는 본문을 제외한다. |
| 논리값 | IS_ACTIVE와 IS_PINNED에 CHAR(1 BYTE), NOT NULL, Y/N CHECK를 적용한다. |
| 금액 | 지출은 원 단위 정수 NUMBER(15)다. 소수 입력은 저장 전 거절한다. |
| 수정 시각 | UPDATED_AT은 최초 INSERT에서 NULL이다. 첫 수정부터 DB 시각을 기록한다. |
| 참조 무결성 | [복합 FK 두 건](physical-rules.md)으로 점유 사원과 문서 작성자, 처리 이력과 단계의 문서·회차를 검증한다. |

## 적용 기준

- Oracle 19c SQL 문법을 기준으로 삼았다. 실제 설치 버전은 미정이다. 문자 집합 AL32UTF8, 표준 문자열 크기, 업무 시간대 Asia/Seoul을 가정한다. 컬럼 길이와 명세에 없던 기본값은 제안이다.
- NULL 열의 N은 필수, Y는 선택이다. 기본값이 없으면 입력 책임은 호출 측에 있다. 선택 속성도 상신·반려·삭제 등의 사건에서는 필수일 수 있다.
- 일반 ID는 NUMBER(19)와 Java Long을 사용한다. SEQ_테이블명으로 표기한 행은 MyBatis가 해당 시퀀스의 NEXTVAL을 받아 넣는다. 1부터 시작하고 최대값은 9223372036854775807로 제한한다. 네 문서 상세의 공유 PK와 사번 카운터의 연도 PK는 직접 지정한다.
- 업무 날짜는 DATE와 LocalDate로 매핑하고 시각 성분을 00시로 제한한다. 사건 시각은 TIMESTAMP(6)와 LocalDateTime을 사용한다. DB 시계에서 서울 시각으로 변환한 값을 생성 시각의 기본값과 수정 SQL에 공통으로 쓴다. 표의 DB_NOW는 아래 표현식을 가리키는 문서상 약칭이다.

```sql
CAST(SYSTIMESTAMP AT TIME ZONE 'Asia/Seoul' AS TIMESTAMP(6))
```

- 한글 이름·제목은 VARCHAR2(n CHAR), 길이가 고정된 Y/N 플래그는 CHAR(1 BYTE), 길이가 긴 본문은 CLOB을 사용한다. 애플리케이션은 공백 입력, 문자 수와 저장 바이트 한계를 검증한다. 금액은 원 단위 정수, 연차는 0.5일 단위로 관리한다.
- [Oracle 자료형 참고](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/Data-Types.html)

## 엔티티별 컬럼

키 열은 논리 모델의 단일 키와 참조를 그대로 표시한다. 복합 제약은 [별도 문서](physical-rules.md)에 있다.

### 01. DEPARTMENT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DEPARTMENT_ID | NUMBER(19) | N | PK | SEQ_DEPARTMENT |
| PARENT_ID | NUMBER(19) | Y | FK → DEPARTMENT.DEPARTMENT_ID | — |
| NAME | VARCHAR2(100 CHAR) | N | — | — |
| IS_ACTIVE | CHAR(1 BYTE) | N | — | 'Y' |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 02. JOB_GRADE

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| JOB_GRADE_ID | NUMBER(19) | N | PK | SEQ_JOB_GRADE |
| NAME | VARCHAR2(100 CHAR) | N | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 03. JOB_POSITION

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| JOB_POSITION_ID | NUMBER(19) | N | PK | SEQ_JOB_POSITION |
| NAME | VARCHAR2(100 CHAR) | N | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 04. EMPLOYEE

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| EMPLOYEE_ID | NUMBER(19) | N | PK | SEQ_EMPLOYEE |
| EMPLOYEE_NO | VARCHAR2(8 BYTE) | N | UK | — |
| NAME | VARCHAR2(100 CHAR) | N | — | — |
| DEPARTMENT_ID | NUMBER(19) | N | FK → DEPARTMENT.DEPARTMENT_ID | — |
| JOB_GRADE_ID | NUMBER(19) | N | FK → JOB_GRADE.JOB_GRADE_ID | — |
| JOB_POSITION_ID | NUMBER(19) | Y | FK → JOB_POSITION.JOB_POSITION_ID | — |
| HIRE_DATE | DATE | N | — | — |
| RETIREMENT_DATE | DATE | Y | — | — |
| EMPLOYMENT_STATUS | VARCHAR2(40 BYTE) | N | — | — |
| PHONE | VARCHAR2(30 CHAR) | Y | — | — |
| PROFILE_IMAGE_PATH | VARCHAR2(500 CHAR) | Y | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 05. EMPLOYEE_NO_SEQUENCE

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HIRE_YEAR | NUMBER(4) | N | PK | — |
| LAST_NUMBER | NUMBER(4) | N | — | 0 |

### 06. EMPLOYEE_HISTORY

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HISTORY_ID | NUMBER(19) | N | PK | SEQ_EMPLOYEE_HISTORY |
| EMPLOYEE_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| BEFORE_DEPARTMENT_ID | NUMBER(19) | N | FK → DEPARTMENT.DEPARTMENT_ID | — |
| AFTER_DEPARTMENT_ID | NUMBER(19) | N | FK → DEPARTMENT.DEPARTMENT_ID | — |
| BEFORE_JOB_GRADE_ID | NUMBER(19) | N | FK → JOB_GRADE.JOB_GRADE_ID | — |
| AFTER_JOB_GRADE_ID | NUMBER(19) | N | FK → JOB_GRADE.JOB_GRADE_ID | — |
| BEFORE_JOB_POSITION_ID | NUMBER(19) | Y | FK → JOB_POSITION.JOB_POSITION_ID | — |
| AFTER_JOB_POSITION_ID | NUMBER(19) | Y | FK → JOB_POSITION.JOB_POSITION_ID | — |
| CHANGED_BY | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| CHANGED_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 07. ACCOUNT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| ACCOUNT_ID | NUMBER(19) | N | PK | SEQ_ACCOUNT |
| EMPLOYEE_ID | NUMBER(19) | N | UK · FK → EMPLOYEE.EMPLOYEE_ID | — |
| EMAIL | VARCHAR2(254 CHAR) | N | UK | — |
| PASSWORD_HASH | VARCHAR2(255 BYTE) | Y | — | — |
| ROLE | VARCHAR2(40 BYTE) | N | — | 'EMPLOYEE' |
| ACCOUNT_STATUS | VARCHAR2(40 BYTE) | N | — | — |
| FAILED_LOGIN_COUNT | NUMBER(2) | N | — | 0 |
| LOCKED_UNTIL | TIMESTAMP(6) | Y | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 08. AUTH_TOKEN

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| TOKEN_ID | NUMBER(19) | N | PK | SEQ_AUTH_TOKEN |
| ACCOUNT_ID | NUMBER(19) | N | FK → ACCOUNT.ACCOUNT_ID | — |
| TOKEN_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| TOKEN_HASH | VARCHAR2(255 BYTE) | N | UK | — |
| PENDING_EMAIL | VARCHAR2(254 CHAR) | Y | — | — |
| EXPIRES_AT | TIMESTAMP(6) | N | — | — |
| USED_AT | TIMESTAMP(6) | Y | — | — |
| REVOKED_AT | TIMESTAMP(6) | Y | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 09. LOGIN_HISTORY

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HISTORY_ID | NUMBER(19) | N | PK | SEQ_LOGIN_HISTORY |
| ACCOUNT_ID | NUMBER(19) | Y | FK → ACCOUNT.ACCOUNT_ID | — |
| LOGIN_RESULT | VARCHAR2(40 BYTE) | N | — | — |
| FAILURE_REASON | VARCHAR2(80 CHAR) | Y | — | — |
| LOGIN_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 10. ADMIN_ACTION_HISTORY

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HISTORY_ID | NUMBER(19) | N | PK | SEQ_ADMIN_ACTION_HISTORY |
| ADMIN_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| ACTION_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| TARGET_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| TARGET_ID | NUMBER(19) | N | — | — |
| DESCRIPTION | VARCHAR2(500 CHAR) | N | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 11. APPROVAL_DOCUMENT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DOCUMENT_ID | NUMBER(19) | N | PK | SEQ_APPROVAL_DOCUMENT |
| AUTHOR_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| SOURCE_DOCUMENT_ID | NUMBER(19) | Y | FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| DOCUMENT_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| TITLE | VARCHAR2(200 CHAR) | Y | — | — |
| CONTENT | CLOB | Y | — | — |
| DOCUMENT_STATUS | VARCHAR2(40 BYTE) | N | — | 'DRAFT' |
| SUBMISSION_NO | NUMBER(9) | N | — | 0 |
| SUBMITTED_AT | TIMESTAMP(6) | Y | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 12. APPROVAL_STEP

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| STEP_ID | NUMBER(19) | N | PK | SEQ_APPROVAL_STEP |
| DOCUMENT_ID | NUMBER(19) | N | FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| SUBMISSION_NO | NUMBER(9) | N | — | — |
| STEP_ORDER | NUMBER(2) | N | — | — |
| APPROVER_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| STEP_STATUS | VARCHAR2(40 BYTE) | N | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 13. APPROVAL_HISTORY

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HISTORY_ID | NUMBER(19) | N | PK | SEQ_APPROVAL_HISTORY |
| DOCUMENT_ID | NUMBER(19) | N | FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| SUBMISSION_NO | NUMBER(9) | N | — | — |
| STEP_ID | NUMBER(19) | Y | FK → APPROVAL_STEP.STEP_ID | — |
| ACTOR_ID | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |
| ACTION_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| BEFORE_STATUS | VARCHAR2(40 BYTE) | N | — | — |
| AFTER_STATUS | VARCHAR2(40 BYTE) | N | — | — |
| ACTION_COMMENT | VARCHAR2(1000 CHAR) | Y | — | — |
| OLD_APPROVER_ID | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |
| NEW_APPROVER_ID | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 14. LEAVE_REQUEST

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DOCUMENT_ID | NUMBER(19) | N | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| LEAVE_TYPE | VARCHAR2(40 BYTE) | Y | — | — |
| START_DATE | DATE | Y | — | — |
| END_DATE | DATE | Y | — | — |
| REQUESTED_DAYS | NUMBER(5,1) | Y | — | — |
| CANCELLED_AT | TIMESTAMP(6) | Y | — | — |

### 15. LEAVE_CANCEL_REQUEST

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DOCUMENT_ID | NUMBER(19) | N | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| ORIGINAL_LEAVE_ID | NUMBER(19) | Y | FK → LEAVE_REQUEST.DOCUMENT_ID | — |

### 16. WORK_REPORT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DOCUMENT_ID | NUMBER(19) | N | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| SUBJECT | VARCHAR2(200 CHAR) | Y | — | — |
| RESULT_TEXT | CLOB | Y | — | — |

### 17. EXPENSE_REPORT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| DOCUMENT_ID | NUMBER(19) | N | PK · FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| PURPOSE | VARCHAR2(500 CHAR) | Y | — | — |
| AMOUNT | NUMBER(15) | Y | — | — |

### 18. LEAVE_BALANCE

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| LEAVE_BALANCE_ID | NUMBER(19) | N | PK | SEQ_LEAVE_BALANCE |
| EMPLOYEE_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| LEAVE_YEAR | NUMBER(4) | N | — | — |
| GRANTED_DAYS | NUMBER(5,1) | N | — | — |
| USED_DAYS | NUMBER(5,1) | N | — | 0 |
| RESERVED_DAYS | NUMBER(5,1) | N | — | 0 |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |

### 19. LEAVE_HISTORY

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| HISTORY_ID | NUMBER(19) | N | PK | SEQ_LEAVE_HISTORY |
| LEAVE_BALANCE_ID | NUMBER(19) | N | FK → LEAVE_BALANCE.LEAVE_BALANCE_ID | — |
| DOCUMENT_ID | NUMBER(19) | Y | FK → APPROVAL_DOCUMENT.DOCUMENT_ID | — |
| SUBMISSION_NO | NUMBER(9) | Y | — | — |
| ORIGINAL_LEAVE_ID | NUMBER(19) | Y | FK → LEAVE_REQUEST.DOCUMENT_ID | — |
| CHANGE_TYPE | VARCHAR2(40 BYTE) | N | — | — |
| GRANTED_DELTA | NUMBER(5,1) | N | — | 0 |
| USED_DELTA | NUMBER(5,1) | N | — | 0 |
| RESERVED_DELTA | NUMBER(5,1) | N | — | 0 |
| ACTOR_ID | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |
| REASON | VARCHAR2(500 CHAR) | Y | — | — |
| ADJUSTMENT_KEY | VARCHAR2(64 BYTE) | Y | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |

### 20. LEAVE_SLOT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| SLOT_ID | NUMBER(19) | N | PK | SEQ_LEAVE_SLOT |
| LEAVE_REQUEST_ID | NUMBER(19) | N | FK → LEAVE_REQUEST.DOCUMENT_ID | — |
| EMPLOYEE_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| LEAVE_DATE | DATE | N | — | — |
| TIME_SLOT | VARCHAR2(2 BYTE) | N | — | — |

### 21. NOTICE

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| NOTICE_ID | NUMBER(19) | N | PK | SEQ_NOTICE |
| AUTHOR_ID | NUMBER(19) | N | FK → EMPLOYEE.EMPLOYEE_ID | — |
| TITLE | VARCHAR2(200 CHAR) | N | — | — |
| CONTENT | CLOB | N | — | — |
| VISIBILITY | VARCHAR2(40 BYTE) | N | — | — |
| DEPARTMENT_ID | NUMBER(19) | Y | FK → DEPARTMENT.DEPARTMENT_ID | — |
| IS_PINNED | CHAR(1 BYTE) | N | — | 'N' |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| UPDATED_AT | TIMESTAMP(6) | Y | — | — |
| DELETED_AT | TIMESTAMP(6) | Y | — | — |
| DELETED_BY | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |

### 22. NOTICE_ATTACHMENT

| 컬럼 | Oracle | NULL | 키와 참조 | 기본값 또는 발급원 |
|---|---|---|---|---|
| ATTACHMENT_ID | NUMBER(19) | N | PK | SEQ_NOTICE_ATTACHMENT |
| NOTICE_ID | NUMBER(19) | N | FK → NOTICE.NOTICE_ID | — |
| ORIGINAL_FILE_NAME | VARCHAR2(255 CHAR) | N | — | — |
| STORED_FILE_NAME | VARCHAR2(100 CHAR) | N | UK | — |
| STORAGE_PATH | VARCHAR2(500 CHAR) | N | — | — |
| FILE_SIZE | NUMBER(15) | N | — | — |
| CONTENT_TYPE | VARCHAR2(128 BYTE) | N | — | — |
| CREATED_AT | TIMESTAMP(6) | N | — | DB_NOW |
| DELETED_AT | TIMESTAMP(6) | Y | — | — |
| DELETED_BY | NUMBER(19) | Y | FK → EMPLOYEE.EMPLOYEE_ID | — |
