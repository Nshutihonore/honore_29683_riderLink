-- =====================================================================
-- File      : 25_trace_tx1_bulk.sql
-- Purpose   : SQL Trace, transaction 1 (SET-BASED): ONE INSERT ... SELECT creates 200 orders. Trace file tag RL_TX1_BULK. Run on its own, in a fresh worksheet.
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

-- The rule blocks weekdays, so pretend it is Saturday for THIS session only (needs the administrator's test clock).
EXEC test_clock_pkg.set_date(DATE '2026-12-12');
EXEC proc_test_cleanup;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'RL_TX1_BULK';
SELECT SYSTIMESTAMP AS tx1_started FROM dual;

-- ===== start tracing =====
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);

-- ===== TRANSACTION 1: one statement, 200 rows =====
INSERT INTO delivery_order (order_id, restaurant_id, order_type_id, order_date, time_ordered, dest_latitude, dest_longitude, status)
SELECT '0x' || TO_CHAR(seq_order_id.NEXTVAL, 'FMXXXXXXXXXX'),
       (SELECT MIN(restaurant_id) FROM restaurant),
       (SELECT MIN(order_type_id) FROM order_type),
       TRUNC(SYSDATE), SYSDATE, -1.9441, 30.0619, 'NEW'
  FROM dual
CONNECT BY LEVEL <= 200;
COMMIT;

-- ===== stop tracing =====
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE;

SELECT COUNT(*) AS orders_created FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619;

-- Where is the trace file? (copy this path; you need it for TKPROF)
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

-- Clean up the 200 test orders (still pretending it is Saturday), then give the real clock back.
EXEC proc_test_cleanup;
EXEC test_clock_pkg.clear_date;
