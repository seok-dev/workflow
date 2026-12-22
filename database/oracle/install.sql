-- 빈 개발 스키마 전용. 성공해도 SQL*Plus 세션은 유지한다.
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON
DECLARE
    n NUMBER;
BEGIN
    SELECT COUNT(*) INTO n FROM user_objects
    WHERE object_type IN ('TABLE', 'SEQUENCE') AND object_name NOT LIKE 'BIN$%';
    IF n > 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Expected an empty schema. See README.md.');
    END IF;
END;
/
@@ddl/01-sequences.sql
@@ddl/02-organization.sql
@@finish.sql
