-- 테스트 전용 세션에서 실행. 기존 데이터와 번호가 충돌하면 중단한다.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON
SET SQLBLANKLINES ON
DECLARE
    PROCEDURE reject(stmt VARCHAR2, code NUMBER) IS
    BEGIN
        EXECUTE IMMEDIATE stmt;
        RAISE_APPLICATION_ERROR(-20004, 'Unexpected success: ' || stmt);
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> code THEN RAISE; END IF;
    END;
BEGIN
    SAVEPOINT wf_checks;
    INSERT INTO department (department_id, name) VALUES (90001, 'WF_TEST_ROOT');
    reject(q'[INSERT INTO department (department_id,name) VALUES (90002,'WF_TEST_ROOT')]', -1);
    reject(q'[INSERT INTO department (department_id,name) VALUES (90001,'WF_OTHER')]', -1);
    reject('INSERT INTO department (department_id,name) VALUES (90002,NULL)', -1400);
    reject(q'[UPDATE department SET is_active='X' WHERE department_id=90001]', -2290);
    reject('UPDATE department SET parent_id=90001 WHERE department_id=90001', -2290);
    reject('UPDATE department SET parent_id=-1 WHERE department_id=90001', -2291);
    reject('INSERT INTO employee_no_sequence VALUES (2026,-1)', -2290);
    ROLLBACK TO wf_checks;
    DBMS_OUTPUT.PUT_LINE('PASS constraints');
END;
/
