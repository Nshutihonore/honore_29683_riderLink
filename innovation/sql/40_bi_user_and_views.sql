-- =====================================================================
-- File      : 40_bi_user_and_views.sql
-- Purpose   : Phase VII innovation (Streamlit app): one audit view, a read-only role and the user BI_USER used by the dashboard pages.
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

-- Why a separate user: the dashboard must only SEE data. BI_USER can read six views and nothing else:
-- no table, no INSERT/UPDATE/DELETE, no procedure, no audit table. The weekday/holiday rule and every other
-- business rule stay in PL/SQL (Phases V and VI); the dashboard cannot bypass them because it cannot write at all.
-- No password is stored in this file: SQL Developer asks for it when you run the script.
-- Safe to run again.

-- 1. Audit view for the security-monitoring page (READ ONLY: nobody can change the log through it)
CREATE OR REPLACE VIEW vw_bi_audit_events AS
SELECT log_id,
       logged_at,
       TRUNC(logged_at)                       AS event_date,
       TO_NUMBER(TO_CHAR(logged_at, 'HH24'))  AS event_hour,
       db_user,
       table_name,
       operation,
       result,
       NVL(reason, '-')                       AS reason,
       rows_affected,
       message
  FROM dml_audit_log
WITH READ ONLY;

-- 2. Clean start
BEGIN EXECUTE IMMEDIATE 'DROP USER bi_user CASCADE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1918 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP ROLE riderlink_bi'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1919 THEN RAISE; END IF; END;
/

-- 3. Role: connect and read six views
CREATE ROLE riderlink_bi;
GRANT CREATE SESSION TO riderlink_bi;
GRANT SELECT ON vw_order_details      TO riderlink_bi;
GRANT SELECT ON vw_daily_summary      TO riderlink_bi;
GRANT SELECT ON vw_city_workload      TO riderlink_bi;
GRANT SELECT ON vw_rider_performance  TO riderlink_bi;
GRANT SELECT ON vw_upcoming_holidays  TO riderlink_bi;
GRANT SELECT ON vw_bi_audit_events    TO riderlink_bi;

-- 4. The user. The password is typed when the script runs and is not saved anywhere.
SET DEFINE ON
ACCEPT bi_pw CHAR PROMPT 'Choose a password for BI_USER (it is not stored in this file): ' HIDE
CREATE USER bi_user IDENTIFIED BY "&bi_pw" DEFAULT TABLESPACE riderlink_data QUOTA 0 ON riderlink_data;
UNDEFINE bi_pw
SET DEFINE OFF
GRANT riderlink_bi TO bi_user;

-- 5. Evidence: who has which rights
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee = 'BI_USER';
SELECT grantee, table_name, privilege FROM dba_tab_privs WHERE grantee = 'RIDERLINK_BI' ORDER BY table_name;
SELECT COUNT(*) AS audit_rows_visible_to_dashboard FROM vw_bi_audit_events;
