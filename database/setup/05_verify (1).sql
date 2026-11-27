-- =====================================================================
-- File     : 05_verify.sql
-- Purpose  : Task 6 - queries that prove each configuration item
-- Student  : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group    : Wednesday (wed)
-- Project  : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course   : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB      : wed_29683_honore_riderlink_db
-- Run as   : honore_admin, connected to the PDB
-- =====================================================================

SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 50
SET FEEDBACK ON
-- Keep a text copy of the output for the submission (create the screenshots folder first).
SPOOL ../../screenshots/05_verify_output.txt

PROMPT === 0. Who and when ===
COLUMN session_user FORMAT A15
COLUMN pdb_name FORMAT A32
SELECT SYS_CONTEXT('USERENV','SESSION_USER') AS session_user,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS TZR') AS run_at
FROM dual;

PROMPT === 1. The PDB exists and is open ===
COLUMN name FORMAT A32
SELECT name, open_mode FROM v$pdbs;

PROMPT === 2. Default and temporary tablespace of the admin user ===
COLUMN username FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users WHERE username = UPPER('honore_admin');

PROMPT === 2b. Quota of the admin user (-1 means unlimited) ===
COLUMN tablespace_name FORMAT A20
SELECT tablespace_name, max_bytes FROM dba_ts_quotas WHERE username = UPPER('honore_admin');

PROMPT === 3. Tablespaces: size, autoextend, increment and maximum size ===
COLUMN tablespace_name FORMAT A20
COLUMN autoextensible FORMAT A14
SELECT d.tablespace_name, 'DATAFILE' AS file_type,
       ROUND(d.bytes/1024/1024)                        AS size_mb,
       d.autoextensible,
       ROUND(d.increment_by*t.block_size/1024/1024)    AS next_mb,
       ROUND(d.maxbytes/1024/1024)                     AS max_mb
FROM dba_data_files d JOIN dba_tablespaces t ON t.tablespace_name = d.tablespace_name
WHERE d.tablespace_name IN (UPPER('riderlink_data'), UPPER('riderlink_idx'))
UNION ALL
SELECT d.tablespace_name, 'TEMPFILE',
       ROUND(d.bytes/1024/1024),
       d.autoextensible,
       ROUND(d.increment_by*t.block_size/1024/1024),
       ROUND(d.maxbytes/1024/1024)
FROM dba_temp_files d JOIN dba_tablespaces t ON t.tablespace_name = d.tablespace_name
WHERE d.tablespace_name = UPPER('riderlink_temp')
ORDER BY 1;

PROMPT === 4. Archive log mode of the database (set at CDB level) ===
COLUMN log_mode FORMAT A15
SELECT name, log_mode FROM v$database;

SPOOL OFF
