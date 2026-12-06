-- =====================================================================
-- File      : 11_test_setup.sql
-- Purpose   : Creates the test log table TEST_RESULT (expected vs actual, PASS/FAIL) and two helper procedures, then clears old test rows and test data. Run once before tests 12 to 15.
-- Student   : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group     : Wednesday (wed)
-- Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course    : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB       : wed_29683_honore_riderlink_db
-- Run as    : honore_admin, connected to the PDB wed_29683_honore_riderlink_db (SQL Developer, F5 Run Script)
-- =====================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
SET DEFINE OFF

BEGIN EXECUTE IMMEDIATE 'DROP TABLE test_result PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -942 THEN RAISE; END IF; END;
/
CREATE TABLE test_result (
  test_seq     NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_test_result_test_seq NOT NULL,
  test_id      VARCHAR2(12)  CONSTRAINT nn_test_result_test_id NOT NULL,
  subprogram   VARCHAR2(40)  CONSTRAINT nn_test_result_subprogram NOT NULL,
  category     VARCHAR2(12)  CONSTRAINT nn_test_result_category NOT NULL,
  description  VARCHAR2(160) CONSTRAINT nn_test_result_description NOT NULL,
  expected     VARCHAR2(80),
  actual       VARCHAR2(80),
  message      VARCHAR2(300),
  status       VARCHAR2(4)   CONSTRAINT nn_test_result_status NOT NULL,
  run_at       TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_test_result_run_at NOT NULL
) TABLESPACE riderlink_data;
ALTER TABLE test_result ADD CONSTRAINT pk_test_result PRIMARY KEY (test_seq) USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE test_result ADD CONSTRAINT ck_test_result_category CHECK (category IN ('NORMAL','EDGE','INVALID','TRANSACTION'));
ALTER TABLE test_result ADD CONSTRAINT ck_test_result_status CHECK (status IN ('PASS','FAIL'));

-- Writes one test row. Autonomous, so a ROLLBACK inside a test can never erase the record of that test.
CREATE OR REPLACE PROCEDURE proc_test_record (
  p_test_id     IN VARCHAR2,
  p_subprogram  IN VARCHAR2,
  p_category    IN VARCHAR2,
  p_description IN VARCHAR2,
  p_expected    IN VARCHAR2,
  p_actual      IN VARCHAR2,
  p_message     IN VARCHAR2 DEFAULT NULL
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO test_result (test_id, subprogram, category, description, expected, actual, message, status)
  VALUES (p_test_id, p_subprogram, p_category, p_description,
          SUBSTR(p_expected, 1, 80), SUBSTR(p_actual, 1, 80), SUBSTR(p_message, 1, 300),
          CASE WHEN p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN 'PASS' ELSE 'FAIL' END);
  COMMIT;
END proc_test_record;
/
SHOW ERRORS

-- Removes everything the tests created. Test orders are recognised by their delivery point (-1.9441, 30.0619, central Kigali),
-- which no loaded order has (the loaded data is from India). Assignments disappear with their orders (ON DELETE CASCADE).
CREATE OR REPLACE PROCEDURE proc_test_cleanup
IS
BEGIN
  DELETE FROM audit_log
   WHERE order_id IN (SELECT order_id FROM delivery_order
                       WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619);
  DELETE FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619;
  DELETE FROM rider_workload_snapshot WHERE snapshot_date = TRUNC(SYSDATE);
  COMMIT;
END proc_test_cleanup;
/
SHOW ERRORS

BEGIN proc_test_cleanup; END;
/
SELECT 'orders left by tests' AS check_name, COUNT(*) AS rows_found
  FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619;
