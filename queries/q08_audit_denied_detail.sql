-- =====================================================================
-- File      : q08_audit_denied_detail.sql
-- Purpose   : Audit query 3: every denied attempt with its reason (WEEKDAY or HOLIDAY) and the full message the user saw.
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

SELECT log_id, TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS logged_at, db_user, table_name, operation, reason,
       TO_CHAR(effective_date, 'Dy DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date, message
  FROM dml_audit_log
 WHERE result = 'DENIED'
 ORDER BY log_id DESC;

-- Denied attempts by reason
SELECT reason, COUNT(*) AS denied_attempts FROM dml_audit_log WHERE result = 'DENIED' GROUP BY reason ORDER BY denied_attempts DESC;
