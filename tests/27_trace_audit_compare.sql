-- =====================================================================
-- File      : 27_trace_audit_compare.sql
-- Purpose   : After both traces: shows how many audit rows each transaction wrote (this explains the TKPROF difference).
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

-- Each statement is one audit row. Transaction 1 was one statement; transaction 2 was 200 statements.
SELECT TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI') AS minute, table_name, operation, result,
       COUNT(*) AS audit_rows, SUM(rows_affected) AS rows_changed
  FROM dml_audit_log
 WHERE table_name = 'DELIVERY_ORDER' AND operation = 'INSERT' AND result = 'ALLOWED'
 GROUP BY TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI'), table_name, operation, result
 ORDER BY 1 DESC FETCH FIRST 6 ROWS ONLY;
