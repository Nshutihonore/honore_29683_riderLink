-- =====================================================================
-- File      : 22_fn_holiday_name.sql
-- Purpose   : LOOKUP function: returns the name of the holiday on a given date, or NULL when the date is not a holiday.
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

CREATE OR REPLACE FUNCTION fn_holiday_name (
  p_date IN DATE
) RETURN holidays.holiday_name%TYPE
IS
  l_name holidays.holiday_name%TYPE;
BEGIN
  SELECT holiday_name
    INTO l_name
    FROM holidays
   WHERE holiday_date = TRUNC(p_date);
  RETURN l_name;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN NULL;                       -- not a holiday: this is a normal answer, not an error
END fn_holiday_name;
/
SHOW ERRORS
