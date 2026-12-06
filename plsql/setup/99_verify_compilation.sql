-- =====================================================================
-- File      : 99_verify_compilation.sql
-- Purpose   : Proves that every Phase V object compiled: lists each object with its status and shows USER_ERRORS (it must be empty).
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

-- 1. Recompile everything once, in dependency order, so the list below is the final state.
ALTER PACKAGE dispatch_pkg COMPILE SPECIFICATION;
ALTER FUNCTION fn_get_config COMPILE;
ALTER FUNCTION fn_get_vehicle_capacity COMPILE;
ALTER FUNCTION fn_get_active_load COMPILE;
ALTER FUNCTION fn_is_valid_order_code COMPILE;
ALTER FUNCTION fn_rider_can_accept COMPILE;
ALTER PROCEDURE proc_log_denied COMPILE;
ALTER PROCEDURE proc_register_order COMPILE;
ALTER PROCEDURE proc_assign_rider COMPILE;
ALTER PROCEDURE proc_complete_delivery COMPILE;
ALTER PROCEDURE proc_reassign_order COMPILE;
ALTER PACKAGE dispatch_pkg COMPILE BODY;

-- 2. Every object and its status (all must say VALID).
SELECT object_type, object_name, status, TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI:SS') AS compiled_at
  FROM user_objects
 WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
   AND (object_name LIKE 'FN\_%' ESCAPE '\' OR object_name LIKE 'PROC\_%' ESCAPE '\' OR object_name = 'DISPATCH_PKG')
 ORDER BY object_type, object_name;

-- 3. Compilation errors and warnings: this must return NO ROWS.
SELECT name, type, line, position, text
  FROM user_errors
 ORDER BY name, type, sequence;

-- 4. One-line verdict.
SELECT CASE WHEN invalid_count = 0 AND error_count = 0
            THEN 'ALL PHASE V OBJECTS COMPILED WITHOUT ERRORS'
            ELSE 'PROBLEM: ' || invalid_count || ' invalid object(s), ' || error_count || ' error line(s)' END AS verdict
  FROM (SELECT (SELECT COUNT(*) FROM user_objects
                 WHERE status <> 'VALID'
                   AND object_type IN ('FUNCTION','PROCEDURE','PACKAGE','PACKAGE BODY')) AS invalid_count,
               (SELECT COUNT(*) FROM user_errors) AS error_count
          FROM dual);

-- 5. Proof that the package keeps its helpers private: only these members are visible to other users.
SELECT object_name, procedure_name FROM user_procedures
 WHERE object_name = 'DISPATCH_PKG' AND procedure_name IS NOT NULL ORDER BY procedure_name;
