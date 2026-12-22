WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON
DECLARE
    n NUMBER;
    PROCEDURE verify(label VARCHAR2, actual NUMBER, expected NUMBER) IS
    BEGIN
        IF actual <> expected THEN
            RAISE_APPLICATION_ERROR(-20003, label || ': ' || actual || ' expected ' || expected);
        END IF;
    END;
BEGIN
    SELECT COUNT(*) INTO n FROM user_tables WHERE dropped = 'NO';
    verify('tables', n, 22);
    SELECT COUNT(*) INTO n FROM user_tab_columns c JOIN user_tables t USING (table_name)
        WHERE t.dropped = 'NO';
    verify('columns', n, 162);
    SELECT COUNT(*) INTO n FROM user_sequences;
    verify('sequences', n, 17);
    SELECT COUNT(*) INTO n FROM user_sequences
        WHERE min_value = 1 AND max_value = 9223372036854775807 AND increment_by = 1
          AND cycle_flag = 'N' AND cache_size = 20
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
    verify('sequence options', n, 17);
    SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_type = 'P' AND table_name NOT LIKE 'BIN$%';
    verify('primary keys', n, 22);
    SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_type = 'U' AND table_name NOT LIKE 'BIN$%';
    verify('unique keys', n, 12);
    SELECT COUNT(*) INTO n FROM user_constraints WHERE constraint_type = 'R' AND table_name NOT LIKE 'BIN$%';
    verify('foreign keys', n, 43);
    SELECT COUNT(*) INTO n FROM user_constraints c JOIN user_cons_columns k USING (constraint_name)
        WHERE c.constraint_type = 'R' AND k.position = 2;
    verify('composite foreign keys', n, 2);
    SELECT COUNT(*) INTO n FROM user_constraints WHERE table_name NOT LIKE 'BIN$%'
        AND (status <> 'ENABLED' OR validated <> 'VALIDATED');
    verify('invalid constraints', n, 0);
    SELECT COUNT(*) INTO n FROM user_indexes WHERE uniqueness = 'UNIQUE' AND status = 'VALID'
        AND index_name IN ('UK_DEPT_PARENT_NAME','UK_STEP_PENDING','UK_LEAVE_EVENT','UK_LEAVE_RESTORE');
    verify('unique function indexes', n, 4);
    SELECT COUNT(*) INTO n FROM user_tab_comments WHERE comments IS NOT NULL AND table_name NOT LIKE 'BIN$%';
    verify('table comments', n, 22);
    SELECT COUNT(*) INTO n FROM user_col_comments WHERE comments IS NOT NULL AND table_name NOT LIKE 'BIN$%';
    verify('column comments', n, 162);
    DBMS_OUTPUT.PUT_LINE('PASS schema');
END;
/
