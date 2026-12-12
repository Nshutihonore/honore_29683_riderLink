-- =====================================================================
-- File     : 03_tablespaces.sql
-- Purpose  : Task 3 - data, index and temporary tablespaces; defaults and quotas for the admin user
-- Student  : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group    : Wednesday (wed)
-- Project  : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course   : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB      : wed_29683_honore_riderlink_db
-- Run as   : honore_admin, connected to the PDB (a DBA can create tablespaces)
-- =====================================================================

SET ECHO ON
SET LINESIZE 200
SHOW USER
SHOW CON_NAME
-- Both lines must show honore_admin and WED_29683_HONORE_RIDERLINK_DB. If not, reconnect:
-- CONNECT honore_admin@//192.168.245.128:1521/wed_29683_honore_riderlink_db   (you are asked for the password)

-- If DB_CREATE_FILE_DEST is empty, add a file name to each statement, for example:
--   DATAFILE '/opt/oracle/oradata/.../riderlink_data01.dbf' SIZE 100M ...
-- Otherwise the statements work as written (Oracle Managed Files).

-- Data tablespace: 100M, grows by 10M, maximum 1G.
CREATE TABLESPACE riderlink_data
  DATAFILE SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace: 50M, grows by 10M, maximum 500M.
CREATE TABLESPACE riderlink_idx
  DATAFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace: 50M, grows by 10M, maximum 500M.
CREATE TEMPORARY TABLESPACE riderlink_temp
  TEMPFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Defaults and unlimited quota for the admin user.
ALTER USER honore_admin
  DEFAULT TABLESPACE riderlink_data
  TEMPORARY TABLESPACE riderlink_temp
  QUOTA UNLIMITED ON riderlink_data
  QUOTA UNLIMITED ON riderlink_idx;

-- Quick check (the full check is in 05_verify.sql).
COLUMN username FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users WHERE username = UPPER('honore_admin');
