-- =====================================================================
-- File     : 06_em_express.sql
-- Purpose  : Task 5 - HTTPS port 5583 for EM Express in the PDB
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

-- EM Express needs your Oracle version to include it. Check the version first.
-- (Oracle 23ai no longer ships EM Express; in that case use SQL Developer's DBA panel
-- and show the same information - see screenshots/README.md.)
SELECT banner FROM v$version;
SHOW PARAMETER dispatchers
-- If DISPATCHERS has no XDB entry, EM Express will not answer. Set it, for example:
-- ALTER SYSTEM SET dispatchers = '(PROTOCOL=TCP)(SERVICE=<your_sid>XDB)' SCOPE=BOTH;

ALTER SESSION SET CONTAINER = wed_29683_honore_riderlink_db;
SHOW CON_NAME

-- Port 55xx where xx = last two digits of the student ID (29683 -> 5583).
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5583);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;

-- Make sure the listener knows the XDB service.
ALTER SYSTEM REGISTER;

-- Then open  https://localhost:5583/em  in a browser (accept the certificate warning),
-- and log in as honore_admin with the password you chose in script 01. Leave the Container field empty.
