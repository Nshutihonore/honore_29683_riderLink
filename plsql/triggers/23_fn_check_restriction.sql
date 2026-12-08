-- =====================================================================
-- File      : 23_fn_check_restriction.sql
-- Purpose   : THE RULE FUNCTION: tells whether a day is forbidden for INSERT/UPDATE/DELETE. Returns HOLIDAY, WEEKDAY or OK. With no date it checks today.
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

-- Rule:  Monday to Friday = WEEKDAY (forbidden).   A public holiday of the upcoming month = HOLIDAY (forbidden).
-- "Upcoming month" is the window that starts today and ends one calendar month later (end not included):
--     [ today , ADD_MONTHS(today, 1) )
-- ADD_MONTHS moves to the same day number next month and, when that day does not exist, to the last day of that month
-- (31 January -> 28 February; 31 December -> 31 January of the next year), so month ends and the year end need no special code.
-- A holiday is checked first, so a holiday that falls on a weekday is reported as HOLIDAY.
CREATE OR REPLACE FUNCTION fn_check_restriction (
  p_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  l_today      DATE := test_clock_pkg.today;            -- real today, or the pretend date used for testing
  l_day        DATE := TRUNC(NVL(p_date, l_today));     -- the day to check
  l_window_end DATE := ADD_MONTHS(l_today, 1);          -- first day AFTER the upcoming-month window
  l_holidays   PLS_INTEGER;
BEGIN
  SELECT COUNT(*)
    INTO l_holidays
    FROM holidays
   WHERE holiday_date  = l_day
     AND holiday_date >= l_today
     AND holiday_date <  l_window_end;

  IF l_holidays > 0 THEN
    RETURN 'HOLIDAY';
  END IF;

  -- Day name in English whatever the language or territory of the session (TO_CHAR 'D' would change with NLS settings).
  IF TO_CHAR(l_day, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('MON','TUE','WED','THU','FRI') THEN
    RETURN 'WEEKDAY';
  END IF;

  RETURN 'OK';
END fn_check_restriction;
/
SHOW ERRORS
