-- 시퀀스와 조직 테이블 3개이 준비된 시점부터 설치
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON
DECLARE
    n NUMBER;
BEGIN
    SELECT COUNT(*) INTO n FROM user_tables WHERE dropped = 'NO';
    IF n <> 3 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Expected only the three organization tables.');
    END IF;
    SELECT COUNT(*) INTO n FROM user_tables WHERE table_name IN ('DEPARTMENT','JOB_GRADE','JOB_POSITION');
    IF n <> 3 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Complete 02-organization.sql first.');
    END IF;
    SELECT COUNT(*) INTO n FROM user_sequences WHERE min_value = 1 AND max_value = 9223372036854775807
        AND increment_by = 1 AND cycle_flag = 'N' AND cache_size = 20
          AND sequence_name IN (
            'SEQ_DEPARTMENT',
            'SEQ_JOB_GRADE',
            'SEQ_JOB_POSITION',
            'SEQ_EMPLOYEE',
            'SEQ_EMPLOYEE_HISTORY',
            'SEQ_ACCOUNT',
            'SEQ_AUTH_TOKEN',
            'SEQ_LOGIN_HISTORY',
            'SEQ_ADMIN_ACTION_HISTORY',
            'SEQ_APPROVAL_DOCUMENT',
            'SEQ_APPROVAL_STEP',
            'SEQ_APPROVAL_HISTORY',
            'SEQ_LEAVE_BALANCE',
            'SEQ_LEAVE_HISTORY',
            'SEQ_LEAVE_SLOT',
            'SEQ_NOTICE',
            'SEQ_NOTICE_ATTACHMENT'
          );
    IF n <> 17 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Check 01-sequences.sql first.');
    END IF;
END;
/
@@ddl/02b-employees.sql
@@ddl/03-auth.sql
@@ddl/04-approval.sql
@@ddl/05-leave.sql
@@ddl/06-notice.sql
@@ddl/07-foreign-keys.sql
@@ddl/08-indexes.sql
@@ddl/09-comments.sql
@@test/01-schema-validation.sql
