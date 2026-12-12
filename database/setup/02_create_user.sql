-- =====================================================================
-- File     : 02_create_user.sql
-- Purpose  : Task 2 - PDB admin user with the DBA role, and a connection test
-- Student  : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group    : Wednesday (wed)
-- Project  : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course   : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB      : wed_29683_honore_riderlink_db
-- Run as   : SYSDBA, connected to the CDB root, then switches into the PDB
-- =====================================================================

SET ECHO ON
SET LINESIZE 200

ALTER SESSION SET CONTAINER = wed_29683_honore_riderlink_db;
SHOW CON_NAME

-- Oracle needs an ADMIN USER clause when a PDB is created, so honore_admin was created in
-- script 01. This block creates it only if it is missing, so the script is safe to re-run.
SET DEFINE ON
ACCEPT admin_pw CHAR PROMPT 'Password for honore_admin (same one you chose in script 01; not stored in this file): ' HIDE
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM dba_users WHERE username = UPPER('honore_admin');
  IF n = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER honore_admin IDENTIFIED BY "&admin_pw"';
  END IF;
END;
/
UNDEFINE admin_pw

-- The password is typed when the script runs and is never written in the file.
GRANT DBA TO honore_admin;
GRANT CREATE SESSION TO honore_admin;

-- Show the grant.
COLUMN grantee FORMAT A20
COLUMN granted_role FORMAT A20
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee = UPPER('honore_admin');

-- Connection test: connect as the new user directly to the PDB service.
-- Host 192.168.245.128 and port 1521 come from "lsnrctl status" on this computer. Change them if the address changes.
-- SQL Developer asks for the password of honore_admin here.
CONNECT honore_admin@//192.168.245.128:1521/wed_29683_honore_riderlink_db
SHOW USER
SHOW CON_NAME
SELECT SYS_CONTEXT('USERENV','SESSION_USER') AS session_user,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZR') AS checked_at
FROM dual;
-- Take the Task 2 screenshot here (it must show the PDB name, the user and the time).
