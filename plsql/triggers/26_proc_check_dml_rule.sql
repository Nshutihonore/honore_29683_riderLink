-- =====================================================================
-- File      : 26_proc_check_dml_rule.sql
-- Purpose   : Procedure called by every trigger: applies the rule, logs the attempt and, when the day is forbidden, cancels the statement with a clear message (ORA-20101 weekday, ORA-20102 holiday).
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

CREATE OR REPLACE PROCEDURE proc_check_dml_rule (
  p_table_name  IN VARCHAR2,
  p_operation   IN VARCHAR2,
  p_log_allowed IN BOOLEAN DEFAULT TRUE      -- the compound trigger logs ALLOWED itself, after it has counted the rows
)
IS
  c_err_weekday CONSTANT PLS_INTEGER := -20101;
  c_err_holiday CONSTANT PLS_INTEGER := -20102;
  l_day     DATE := test_clock_pkg.today;
  l_reason  VARCHAR2(10);
  l_message dml_audit_log.message%TYPE;
  l_dayname VARCHAR2(20) := TO_CHAR(test_clock_pkg.today, 'Dy DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH');
BEGIN
  l_reason := fn_check_restriction;                       -- today (or the pretend date)

  IF l_reason = 'WEEKDAY' THEN
    l_message := 'DENIED: ' || p_operation || ' on ' || p_table_name ||
                 ' is not allowed on weekdays (Monday to Friday). Today is ' || l_dayname ||
                 '. Please try again on Saturday or Sunday.';
    proc_log_dml_attempt(p_table_name, p_operation, 'DENIED', l_reason, l_message, NULL, l_day);   -- saved first ...
    RAISE_APPLICATION_ERROR(c_err_weekday, l_message);                                            -- ... then the statement is cancelled

  ELSIF l_reason = 'HOLIDAY' THEN
    l_message := 'DENIED: ' || p_operation || ' on ' || p_table_name ||
                 ' is not allowed on public holidays. ' || l_dayname || ' is a holiday (' ||
                 fn_holiday_name(l_day) || '). Please try again on a Saturday or Sunday that is not a holiday.';
    proc_log_dml_attempt(p_table_name, p_operation, 'DENIED', l_reason, l_message, NULL, l_day);
    RAISE_APPLICATION_ERROR(c_err_holiday, l_message);

  ELSIF p_log_allowed THEN
    proc_log_dml_attempt(p_table_name, p_operation, 'ALLOWED', l_reason,
                         'ALLOWED: ' || p_operation || ' on ' || p_table_name || ' on ' || l_dayname || '.',
                         NULL, l_day);
  END IF;
END proc_check_dml_rule;
/
SHOW ERRORS
