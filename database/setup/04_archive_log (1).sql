-- =====================================================================
-- File     : 04_archive_log.sql
-- Purpose  : Task 4 - show the archive log mode; local-only steps to enable ARCHIVELOG
-- Student  : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group    : Wednesday (wed)
-- Project  : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course   : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB      : wed_29683_honore_riderlink_db
-- Run as   : SYSDBA, connected to the CDB root
-- =====================================================================

SET ECHO ON
SET LINESIZE 200

-- Why archive logging cannot be enabled for one PDB:
-- Archiving works on the redo log. All PDBs in a container database share one set of redo
-- logs and one control file, which belong to the CDB, not to a PDB. Archive log mode is a
-- property of that shared redo stream, so it is switched on for the whole CDB (SYSDBA, with
-- a restart to the MOUNT state) and every PDB in it follows the same mode.

-- 1. Check the current mode.
COLUMN name FORMAT A15
COLUMN log_mode FORMAT A15
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST
-- (In SQL Developer, which does not run ARCHIVE LOG LIST, the SELECT above is enough.)
SHOW PARAMETER db_recovery_file_dest

-- 2. LOCAL INSTALLATION ONLY. Do NOT run on the shared lab server.
-- The lines below are commented out on purpose. On your own computer remove the "-- "
-- at the start of each line, run them one by one, then take a screenshot of the result.
-- Archived logs need a recovery area. In Command Prompt first: mkdir C:\app\Treaky\fra
-- (the db_recovery_file_dest_size shown above was 0 on my installation, so set both):
-- ALTER SYSTEM SET db_recovery_file_dest_size = 10G SCOPE=BOTH;
-- ALTER SYSTEM SET db_recovery_file_dest = 'C:\app\Treaky\fra' SCOPE=BOTH;
-- CONNECT / AS SYSDBA
-- SHUTDOWN IMMEDIATE
-- STARTUP MOUNT
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ALTER PLUGGABLE DATABASE ALL OPEN;
-- SELECT name, log_mode FROM v$database;
-- ARCHIVE LOG LIST
