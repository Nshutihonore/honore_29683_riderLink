-- =====================================================================
-- File      : 25_proc_log_dml_attempt.sql
-- Purpose   : Procedure that writes one row to DML_AUDIT_LOG in its own autonomous transaction, so the row is saved even when the user's statement is cancelled.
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

CREATE OR REPLACE PROCEDURE proc_log_dml_attempt (
  p_table_name     IN dml_audit_log.table_name%TYPE,
  p_operation      IN dml_audit_log.operation%TYPE,
  p_result         IN dml_audit_log.result%TYPE,
  p_reason         IN dml_audit_log.reason%TYPE,
  p_message        IN dml_audit_log.message%TYPE,
  p_rows_affected  IN dml_audit_log.rows_affected%TYPE DEFAULT NULL,
  p_effective_date IN dml_audit_log.effective_date%TYPE DEFAULT NULL
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;       -- own transaction: its COMMIT cannot be undone by the caller's ROLLBACK
BEGIN
  INSERT INTO dml_audit_log
    (db_user, table_name, operation, result, reason, message, rows_affected, effective_date)
  VALUES
    (SYS_CONTEXT('USERENV', 'SESSION_USER'), p_table_name, p_operation, p_result, p_reason,
     p_message, p_rows_affected, p_effective_date);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;                             -- fail closed: if an attempt cannot be recorded, the action is not allowed to go on
END proc_log_dml_attempt;
/
SHOW ERRORS
