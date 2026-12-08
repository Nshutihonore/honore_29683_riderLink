-- =====================================================================
-- File      : 98_verify_phase6_compilation.sql
-- Purpose   : Proves every Phase VI object compiled (VALID) and that the triggers are ENABLED. USER_ERRORS must be empty.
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

ALTER PACKAGE test_clock_pkg COMPILE;
ALTER PACKAGE test_clock_pkg COMPILE BODY;
ALTER FUNCTION fn_holiday_name COMPILE;
ALTER FUNCTION fn_check_restriction COMPILE;
ALTER PROCEDURE proc_log_dml_attempt COMPILE;
ALTER PROCEDURE proc_check_dml_rule COMPILE;
ALTER TRIGGER trg_delivery_order_rule COMPILE;
ALTER TRIGGER trg_order_assignment_rule COMPILE;
ALTER TRIGGER trg_rider_rule COMPILE;
ALTER TRIGGER trg_restaurant_rule COMPILE;
ALTER PROCEDURE proc_search_riders COMPILE;

SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name IN ('TEST_CLOCK_PKG','FN_HOLIDAY_NAME','FN_CHECK_RESTRICTION','PROC_LOG_DML_ATTEMPT','PROC_CHECK_DML_RULE',
                       'TRG_DELIVERY_ORDER_RULE','TRG_ORDER_ASSIGNMENT_RULE','TRG_RIDER_RULE','TRG_RESTAURANT_RULE',
                       'PROC_SEARCH_RIDERS','VW_UPCOMING_HOLIDAYS','VW_MY_DML_AUDIT')
 ORDER BY object_type, object_name;

SELECT trigger_name, table_name, triggering_event, trigger_type, status
  FROM user_triggers
 WHERE trigger_name LIKE 'TRG\_%\_RULE' ESCAPE '\'
 ORDER BY table_name;

SELECT name, type, line, text FROM user_errors ORDER BY name, sequence;

SELECT CASE WHEN bad = 0 AND err = 0 THEN 'ALL PHASE VI OBJECTS COMPILED WITHOUT ERRORS AND ALL 4 TRIGGERS ARE ENABLED'
            ELSE 'PROBLEM: ' || bad || ' invalid or disabled object(s), ' || err || ' error line(s)' END AS verdict
  FROM (SELECT (SELECT COUNT(*) FROM user_objects WHERE status <> 'VALID') +
               (SELECT COUNT(*) FROM user_triggers WHERE trigger_name LIKE 'TRG\_%\_RULE' ESCAPE '\' AND status <> 'ENABLED')
               + (4 - (SELECT COUNT(*) FROM user_triggers WHERE trigger_name LIKE 'TRG\_%\_RULE' ESCAPE '\')) AS bad,
               (SELECT COUNT(*) FROM user_errors) AS err
          FROM dual);
