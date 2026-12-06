-- =====================================================================
-- File      : 07_proc_log_denied.sql
-- Purpose   : Procedure that writes one DENIED row to AUDIT_LOG in its own autonomous transaction, so the record is kept even when the caller rolls back.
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

CREATE OR REPLACE PROCEDURE proc_log_denied (
  p_order_id IN audit_log.order_id%TYPE,
  p_rider_id IN audit_log.rider_id%TYPE,
  p_reason   IN audit_log.reason%TYPE
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;   -- its COMMIT affects only this procedure, never the caller's work
BEGIN
  INSERT INTO audit_log (order_id, rider_id, outcome, reason)
  VALUES (p_order_id, p_rider_id, 'DENIED', p_reason);
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;                      -- an autonomous transaction must end with COMMIT or ROLLBACK
    RAISE;
END proc_log_denied;
/
SHOW ERRORS
