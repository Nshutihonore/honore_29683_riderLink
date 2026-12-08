-- =====================================================================
-- File      : q07_audit_summary.sql
-- Purpose   : Audit query 2: attempts per user, table, operation and result (GROUP BY), with the share of denied attempts per user.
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

SELECT db_user, table_name, operation, result, COUNT(*) AS attempts
  FROM dml_audit_log
 GROUP BY db_user, table_name, operation, result
 ORDER BY db_user, table_name, operation, result;

-- Share of denied attempts per user (window function)
SELECT db_user,
       COUNT(*) AS attempts,
       SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END) AS denied,
       ROUND(100 * SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END) / COUNT(*), 1) AS denied_pct,
       ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (), 1) AS share_of_all_attempts_pct
  FROM dml_audit_log
 GROUP BY db_user
 ORDER BY attempts DESC;
