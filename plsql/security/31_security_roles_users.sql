-- =====================================================================
-- File      : 31_security_roles_users.sql
-- Purpose   : Access control: two roles (dispatcher, reader), two users, and the exact rights each one gets. Nobody except the owner may change data directly; dispatchers work through the PL/SQL procedures. Run as honore_admin.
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

-- Principle: least privilege. Each person gets only what the job needs, through a role, never directly on the tables.
-- Safe to run again.

-- 0. Clean start
BEGIN EXECUTE IMMEDIATE 'DROP USER dispatcher_user CASCADE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1918 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP USER reader_user CASCADE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1918 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP ROLE riderlink_dispatcher'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1919 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP ROLE riderlink_reader'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -1919 THEN RAISE; END IF; END;
/

-- 1. A view that shows a user only his own audit rows (the audit table itself stays closed to everyone but the owner).
CREATE OR REPLACE VIEW vw_my_dml_audit AS
SELECT log_id, logged_at, table_name, operation, result, reason, message, rows_affected
  FROM dml_audit_log
 WHERE db_user = SYS_CONTEXT('USERENV', 'SESSION_USER');

-- 2. Roles
CREATE ROLE riderlink_reader;
CREATE ROLE riderlink_dispatcher;

-- Reader: can connect and read the reporting views only. No access to base tables, no DML, no procedures.
GRANT CREATE SESSION TO riderlink_reader;
GRANT SELECT ON vw_order_details      TO riderlink_reader;
GRANT SELECT ON vw_daily_summary      TO riderlink_reader;
GRANT SELECT ON vw_city_workload      TO riderlink_reader;
GRANT SELECT ON vw_rider_performance  TO riderlink_reader;
GRANT SELECT ON vw_delivered_orders   TO riderlink_reader;
GRANT SELECT ON vw_upcoming_holidays  TO riderlink_reader;

-- Dispatcher: can connect, read the data a dispatcher needs, and run the business procedures.
-- No INSERT, UPDATE or DELETE on any table: changes happen only inside the procedures (which still obey the weekday/holiday triggers).
GRANT riderlink_reader TO riderlink_dispatcher;
GRANT SELECT ON delivery_order    TO riderlink_dispatcher;
GRANT SELECT ON order_assignment  TO riderlink_dispatcher;
GRANT SELECT ON rider             TO riderlink_dispatcher;
GRANT SELECT ON restaurant        TO riderlink_dispatcher;
GRANT SELECT ON order_type        TO riderlink_dispatcher;
GRANT SELECT ON vehicle_type      TO riderlink_dispatcher;
GRANT SELECT ON holidays          TO riderlink_dispatcher;
GRANT SELECT ON vw_my_dml_audit   TO riderlink_dispatcher;
GRANT EXECUTE ON proc_register_order    TO riderlink_dispatcher;
GRANT EXECUTE ON proc_assign_rider      TO riderlink_dispatcher;
GRANT EXECUTE ON proc_complete_delivery TO riderlink_dispatcher;
GRANT EXECUTE ON proc_reassign_order    TO riderlink_dispatcher;
GRANT EXECUTE ON dispatch_pkg           TO riderlink_dispatcher;
GRANT EXECUTE ON fn_check_restriction   TO riderlink_dispatcher;
-- NOT granted to anybody: test_clock_pkg (nobody can fake the date), proc_log_dml_attempt, proc_check_dml_rule,
-- INSERT/UPDATE/DELETE on any table, any right on dml_audit_log, app_config and holidays (only the owner changes them).

-- 3. Users. The passwords are typed when the script runs and are never written in the file.
SET DEFINE ON
ACCEPT disp_pw CHAR PROMPT 'Choose a password for DISPATCHER_USER: ' HIDE
ACCEPT read_pw CHAR PROMPT 'Choose a password for READER_USER: ' HIDE
CREATE USER dispatcher_user IDENTIFIED BY "&disp_pw" DEFAULT TABLESPACE riderlink_data QUOTA 0 ON riderlink_data;
CREATE USER reader_user     IDENTIFIED BY "&read_pw"  DEFAULT TABLESPACE riderlink_data QUOTA 0 ON riderlink_data;
UNDEFINE disp_pw
UNDEFINE read_pw
SET DEFINE OFF
GRANT riderlink_dispatcher TO dispatcher_user;
GRANT riderlink_reader     TO reader_user;

-- 4. Evidence: who has which rights
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('DISPATCHER_USER','READER_USER') ORDER BY grantee;
SELECT grantee, table_name, privilege FROM dba_tab_privs
 WHERE grantee IN ('RIDERLINK_DISPATCHER','RIDERLINK_READER') ORDER BY grantee, table_name, privilege;
