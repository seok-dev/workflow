WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON

DECLARE
    v_user VARCHAR2(128) := USER;
    v_pdb VARCHAR2(128) := SYS_CONTEXT('USERENV', 'CON_NAME');
    v_table_count NUMBER;
    v_sequence_count NUMBER;
BEGIN
    IF v_user <> 'WORKFLOW_TEST' OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> 'WORKFLOW_TEST' THEN
        RAISE_APPLICATION_ERROR(-20101, 'Expected WORKFLOW_TEST.');
    END IF;
    IF v_pdb <> 'FREEPDB1' THEN
        RAISE_APPLICATION_ERROR(-20102, 'Expected FREEPDB1.');
    END IF;

    SELECT COUNT(*) INTO v_table_count FROM USER_TABLES WHERE DROPPED = 'NO';
    SELECT COUNT(*) INTO v_sequence_count FROM USER_SEQUENCES;
    DBMS_OUTPUT.PUT_LINE('User: ' || v_user || ', PDB: ' || v_pdb);
    DBMS_OUTPUT.PUT_LINE('Tables: ' || v_table_count || ', sequences: ' || v_sequence_count);
END;
/

-- 객체가 하나라도 있으면 설치를 생략한다. 일부만 설치된 경우 검증에서 중단한다.
-- install.sql도 마지막에 동일한 검증 파일을 실행한다.
SET DEFINE ON
COLUMN next_script NEW_VALUE next_script NOPRINT
SELECT CASE WHEN COUNT(*) = 0 THEN 'install.sql'
            ELSE 'test/01-schema-validation.sql' END AS next_script
FROM USER_OBJECTS WHERE OBJECT_NAME NOT LIKE 'BIN$%';
@&next_script
EXIT SUCCESS
