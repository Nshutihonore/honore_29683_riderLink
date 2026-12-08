-- =====================================================================
-- File      : 28_trg_order_assignment_rule.sql
-- Purpose   : SIMPLE trigger on ORDER_ASSIGNMENT: stops INSERT, UPDATE and DELETE on weekdays and holidays, and logs every attempt.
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

CREATE OR REPLACE TRIGGER trg_order_assignment_rule
BEFORE INSERT OR UPDATE OR DELETE ON order_assignment
DECLARE
  l_operation VARCHAR2(10);
BEGIN
  l_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  -- Statement-level: one decision and one log row per statement. On a forbidden day this raises ORA-20101 / ORA-20102.
  proc_check_dml_rule('ORDER_ASSIGNMENT', l_operation);
END trg_order_assignment_rule;
/
SHOW ERRORS
