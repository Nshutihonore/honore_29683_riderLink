-- =====================================================================
-- File     : 01_create_pdb.sql
-- Purpose  : Task 1 - create the pluggable database, open it and save its state
-- Student  : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group    : Wednesday (wed)
-- Project  : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course   : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB      : wed_29683_honore_riderlink_db
-- Run as   : SYSDBA, connected to the CDB root (CDB$ROOT)
-- =====================================================================

SET ECHO ON
SET LINESIZE 200
SHOW CON_NAME
-- Expected: CDB$ROOT. If it shows another container, stop and reconnect to the root.

-- Check where new files will go. If DB_CREATE_FILE_DEST has a value (Oracle Managed
-- Files), the CREATE statement below works as written. If it is empty, use the
-- FILE_NAME_CONVERT variant at the bottom of this file instead.
SHOW PARAMETER db_create_file_dest

-- PDB name rule: group_studentID_firstname_project_db, lowercase, starts with a letter,
-- at most 30 characters (29 here).
-- If DB_CREATE_FILE_DEST is empty, set it first (local installation only; use the folder
-- of your own database files, found with: SELECT name FROM v$datafile WHERE rownum <= 3;):
-- ALTER SYSTEM SET db_create_file_dest = 'C:\APP\TREAKY\PRODUCT\21C\ORADATA' SCOPE=BOTH;

SET DEFINE ON
ACCEPT admin_pw CHAR PROMPT 'Choose the password for honore_admin (it is not stored in this file): ' HIDE
CREATE PLUGGABLE DATABASE wed_29683_honore_riderlink_db
  ADMIN USER honore_admin IDENTIFIED BY "&admin_pw";
UNDEFINE admin_pw
-- Oracle gives the admin user the PDB_DBA role here. The DBA role is granted in script 02.

-- Open the PDB and save its state so it opens by itself after a CDB restart.
ALTER PLUGGABLE DATABASE wed_29683_honore_riderlink_db OPEN;
ALTER PLUGGABLE DATABASE wed_29683_honore_riderlink_db SAVE STATE;

-- Confirm.
COLUMN name FORMAT A40
SELECT name, open_mode FROM v$pdbs WHERE name = UPPER('wed_29683_honore_riderlink_db');
COLUMN con_name FORMAT A40
SELECT con_name, state FROM dba_pdb_saved_states WHERE con_name = UPPER('wed_29683_honore_riderlink_db');

-- ---------------------------------------------------------------------
-- Variant for installations WITHOUT Oracle Managed Files (use instead of the
-- CREATE statement above; change the folder to your installation's path):
-- CREATE PLUGGABLE DATABASE wed_29683_honore_riderlink_db
--   ADMIN USER honore_admin IDENTIFIED BY "<your_password>"
--   FILE_NAME_CONVERT = ('pdbseed', 'wed_29683_honore_riderlink_db');
-- ---------------------------------------------------------------------
