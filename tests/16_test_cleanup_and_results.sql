-- =====================================================================
-- File      : 16_test_cleanup_and_results.sql
-- Purpose   : Removes all test data, then shows the full test log and the PASS/FAIL totals. This is the screenshot that proves the tests.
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

BEGIN proc_test_cleanup; END;
/
SELECT 'test orders left in DELIVERY_ORDER' AS check_name, COUNT(*) AS rows_found
  FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619;

-- Totals by category
SELECT category, COUNT(*) AS tests, SUM(CASE WHEN status = 'PASS' THEN 1 ELSE 0 END) AS passed,
       SUM(CASE WHEN status = 'FAIL' THEN 1 ELSE 0 END) AS failed
  FROM test_result GROUP BY category ORDER BY category;

-- Any failure is listed here (must be empty)
SELECT test_id, subprogram, description, expected, actual, message FROM test_result WHERE status = 'FAIL' ORDER BY test_seq;

-- Full log: expected and actual side by side
SELECT test_seq, test_id, subprogram, category, description, expected, actual, status FROM test_result ORDER BY test_seq;

-- Error messages a user sees for the INVALID tests
SELECT test_id, actual AS error_code, message FROM test_result WHERE category = 'INVALID' AND actual LIKE 'ORA%' ORDER BY test_seq;
