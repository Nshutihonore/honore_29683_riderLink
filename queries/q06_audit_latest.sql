-- =====================================================================
-- File      : q06_audit_latest.sql
-- Purpose   : Audit query 1: the 30 most recent attempts, who made them and what happened.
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

SELECT log_id, TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS logged_at, db_user, table_name, operation, result, reason, rows_affected, message
  FROM dml_audit_log
 ORDER BY log_id DESC
 FETCH FIRST 30 ROWS ONLY;
