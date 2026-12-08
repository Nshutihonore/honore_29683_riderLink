-- =====================================================================
-- File      : 26_trace_tx2_rowbyrow.sql
-- Purpose   : SQL Trace, transaction 2 (ROW BY ROW): a loop calls proc_register_order 200 times, one INSERT each. Trace file tag RL_TX2_ROWS. Run on its own, in a fresh worksheet.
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

EXEC test_clock_pkg.set_date(DATE '2026-12-12');
EXEC proc_test_cleanup;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'RL_TX2_ROWS';
SELECT SYSTIMESTAMP AS tx2_started FROM dual;

-- ===== start tracing =====
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

-- ===== TRANSACTION 2: 200 statements, 1 row each =====
DECLARE
  l_rest  restaurant.restaurant_id%TYPE;
  l_otype order_type.order_type_id%TYPE;
  l_id    delivery_order.order_id%TYPE;
BEGIN
  SELECT MIN(restaurant_id) INTO l_rest  FROM restaurant;
  SELECT MIN(order_type_id) INTO l_otype FROM order_type;
  FOR i IN 1 .. 200 LOOP
    proc_register_order(p_restaurant_id => l_rest, p_order_type_id => l_otype,
                        p_dest_latitude => -1.9441, p_dest_longitude => 30.0619, p_order_id => l_id);
  END LOOP;
  COMMIT;
END;
/

-- ===== stop tracing =====
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE;

SELECT COUNT(*) AS orders_created FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619;

-- Where is the trace file? (copy this path; you need it for TKPROF)
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

EXEC proc_test_cleanup;
EXEC test_clock_pkg.clear_date;
