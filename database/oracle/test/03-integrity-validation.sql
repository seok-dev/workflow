WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON
DECLARE
    PROCEDURE reject(stmt VARCHAR2, expected VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE stmt;
        RAISE_APPLICATION_ERROR(-20005, 'Unexpected success');
    EXCEPTION WHEN OTHERS THEN
        IF INSTR(SQLERRM, expected) = 0 THEN RAISE; END IF;
    END;
BEGIN
    SAVEPOINT wf_integrity;
    INSERT INTO department (department_id,name) VALUES (90101,'WF_TEST');
    INSERT INTO job_grade (job_grade_id,name) VALUES (90101,'WF_TEST');
    FOR i IN 1..3 LOOP
        INSERT INTO employee (employee_id,employee_no,name,department_id,job_grade_id,hire_date,employment_status)
            VALUES (90100+i, '2026900'||i, 'WF_TEST',90101,90101,DATE '2026-01-01','EMPLOYED');
    END LOOP;
    INSERT INTO account (account_id,employee_id,email,account_status)
        VALUES (90101,90101,'wf@example.invalid','ACTIVE');
    reject(q'[INSERT INTO account (account_id,employee_id,email,account_status)
        VALUES (90102,90102,'wf@example.invalid','ACTIVE')]', 'UK_ACCOUNT_EMAIL');
    INSERT INTO approval_document (document_id,author_id,document_type,document_status,submission_no)
        VALUES (90101,90101,'LEAVE_REQUEST','PENDING',1);
    INSERT INTO approval_step (step_id,document_id,submission_no,step_order,approver_id,step_status)
        VALUES (90101,90101,1,1,90102,'PENDING');
    reject(q'[INSERT INTO approval_step (step_id,document_id,submission_no,step_order,approver_id,step_status)
        VALUES (90102,90101,1,2,90103,'PENDING')]', 'UK_STEP_PENDING');
    reject(q'[INSERT INTO approval_step (step_id,document_id,submission_no,step_order,approver_id,step_status)
        VALUES (90102,90101,1,2,90102,'WAITING')]', 'UK_STEP_APPROVER');
    reject(q'[INSERT INTO approval_history (history_id,document_id,submission_no,step_id,action_type,before_status,after_status)
        VALUES (90101,90101,2,90101,'APPROVE','PENDING','APPROVED')]', 'FK_HISTORY_STEP_ROUND');
    reject(q'[INSERT INTO approval_history (history_id,document_id,submission_no,step_id,action_type,before_status,after_status,action_comment)
        VALUES (90102,90101,1,90101,'REJECT','PENDING','REJECTED','  ')]', 'CK_HISTORY_REASON');
    INSERT INTO leave_request (document_id) VALUES (90101);
    INSERT INTO leave_slot VALUES (90101,90101,90101,DATE '2026-02-02','AM');
    reject('UPDATE leave_slot SET employee_id=90102 WHERE slot_id=90101','FK_SLOT_DOC_AUTHOR');
    reject(q'[INSERT INTO leave_slot VALUES (90102,90101,90101,DATE '2026-02-02','AM')]', 'UK_SLOT_TIME');
    INSERT INTO leave_slot VALUES (90103,90101,90101,DATE '2026-02-02','PM');
    INSERT INTO leave_balance (leave_balance_id,employee_id,leave_year,granted_days) VALUES (90101,90101,2026,1);
    reject('UPDATE leave_balance SET reserved_days=1.5 WHERE leave_balance_id=90101','CK_BALANCE_DAYS');
    reject('UPDATE leave_balance SET used_days=0.3 WHERE leave_balance_id=90101','CK_BALANCE_UNIT');
    INSERT INTO leave_history (history_id,leave_balance_id,document_id,submission_no,change_type,reserved_delta)
        VALUES (90099,90101,90101,1,'RESERVE',1);
    reject(q'[INSERT INTO leave_history (history_id,leave_balance_id,document_id,submission_no,change_type,reserved_delta)
        VALUES (90100,90101,90101,1,'RESERVE',1)]','UK_LEAVE_EVENT');
    FOR i IN 2..3 LOOP
        INSERT INTO approval_document (document_id,author_id,document_type,document_status,submission_no)
            VALUES (90100+i,90101,'LEAVE_CANCEL_REQUEST','APPROVED',1);
        INSERT INTO leave_cancel_request VALUES (90100+i,90101);
    END LOOP;
    INSERT INTO leave_history (history_id,leave_balance_id,document_id,submission_no,original_leave_id,change_type,used_delta)
        VALUES (90101,90101,90102,1,90101,'RESTORE',-1);
    reject(q'[INSERT INTO leave_history (history_id,leave_balance_id,document_id,submission_no,original_leave_id,change_type,used_delta)
        VALUES (90102,90101,90103,1,90101,'RESTORE',-1)]','UK_LEAVE_RESTORE');
    ROLLBACK TO wf_integrity;
    DBMS_OUTPUT.PUT_LINE('PASS integrity');
END;
/
