-- =====================================================================
-- File      : 24_vw_upcoming_holidays.sql
-- Purpose   : View of the holidays that fall in the upcoming month (today up to one month ahead). The administrator checks it each month to be sure the next holidays are loaded.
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

CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date,
       TO_CHAR(holiday_date, 'Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS weekday,
       holiday_name
  FROM holidays
 WHERE holiday_date >= test_clock_pkg.today
   AND holiday_date <  ADD_MONTHS(test_clock_pkg.today, 1);

SELECT * FROM vw_upcoming_holidays ORDER BY holiday_date;
