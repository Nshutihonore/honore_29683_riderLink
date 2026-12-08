-- =====================================================================
-- File      : 27_trg_delivery_order_rule.sql
-- Purpose   : COMPOUND trigger on DELIVERY_ORDER: checks the weekday/holiday rule once per statement, counts the rows the statement changes, and logs one ALLOWED row with that count.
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

CREATE OR REPLACE TRIGGER trg_delivery_order_rule
FOR INSERT OR UPDATE OR DELETE ON delivery_order
COMPOUND TRIGGER

  -- These variables are shared by all the timing points below. This sharing is the reason for a compound trigger.
  g_operation VARCHAR2(10);
  g_rows      PLS_INTEGER := 0;

  BEFORE STATEMENT IS
  BEGIN
    g_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    g_rows      := 0;
    -- Forbidden day: logs DENIED and raises ORA-20101 / ORA-20102, so the statement stops before it touches one row.
    -- Allowed day: nothing is logged yet (p_log_allowed = FALSE); the ALLOWED row is written after the statement, with the row count.
    proc_check_dml_rule('DELIVERY_ORDER', g_operation, FALSE);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;              -- only counts; no query, no log write per row
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    proc_log_dml_attempt('DELIVERY_ORDER', g_operation, 'ALLOWED', 'OK',
                         'ALLOWED: ' || g_operation || ' on DELIVERY_ORDER changed ' || g_rows || ' row(s).',
                         g_rows, test_clock_pkg.today);
  END AFTER STATEMENT;

END trg_delivery_order_rule;
/
SHOW ERRORS
