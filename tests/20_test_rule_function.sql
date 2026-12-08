-- =====================================================================
-- File      : 20_test_rule_function.sql
-- Purpose   : Tests fn_check_restriction, fn_holiday_name and vw_upcoming_holidays on fixed dates (using the test clock), including week boundaries, a holiday on a weekend, a holiday on a weekday, a month end, the year end and the edge of the upcoming-month window.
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

DECLARE
  g_msg VARCHAR2(500);
  l_n   NUMBER;

  -- chk: what fn_check_restriction says for p_date when 'today' is pretend date p_today
  FUNCTION chk (p_today DATE, p_date DATE) RETURN VARCHAR2 IS
  BEGIN
    test_clock_pkg.set_date(p_today);
    RETURN fn_check_restriction(p_date);
  END;

  PROCEDURE rec (p_id VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, 'fn_check_restriction', p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  -- NORMAL: an ordinary week (7 to 13 December 2026: Monday to Sunday, no holiday in it)
  rec('H-N1','NORMAL','Monday is a weekday','WEEKDAY', chk(DATE '2026-12-07', NULL));
  rec('H-N2','NORMAL','Wednesday is a weekday','WEEKDAY', chk(DATE '2026-12-09', NULL));
  rec('H-N3','NORMAL','Saturday is allowed','OK', chk(DATE '2026-12-12', NULL));
  rec('H-N4','NORMAL','Sunday is allowed','OK', chk(DATE '2026-12-13', NULL));
  rec('H-N5','NORMAL','a holiday on a weekend (Boxing Day, Saturday 26 Dec 2026) is a HOLIDAY','HOLIDAY', chk(DATE '2026-12-26', NULL));

  -- EDGE: boundaries
  rec('H-E1','EDGE','Friday is the last forbidden day','WEEKDAY', chk(DATE '2026-12-11', NULL));
  rec('H-E2','EDGE','Monday is the first forbidden day after the weekend','WEEKDAY', chk(DATE '2026-12-14', NULL));
  rec('H-E3','EDGE','a holiday on a weekday (Christmas, Friday 25 Dec 2026) is reported as HOLIDAY, not WEEKDAY','HOLIDAY', chk(DATE '2026-12-25', NULL));
  rec('H-E4','EDGE','the day before that holiday (Thursday) is an ordinary weekday','WEEKDAY', chk(DATE '2026-12-24', NULL));
  rec('H-E5','EDGE','year end: on 31 Dec 2026 the holiday of 1 Jan 2027 (next year) is in the upcoming month','HOLIDAY', chk(DATE '2026-12-31', DATE '2027-01-01'));
  rec('H-E6','EDGE','year end: 2 Jan 2027 (Saturday holiday) seen from 31 Dec 2026','HOLIDAY', chk(DATE '2026-12-31', DATE '2027-01-02'));
  rec('H-E7','EDGE','month end: on 31 Jan 2027 the holiday of 1 Feb 2027 is in the upcoming month (window ends 28 Feb)','HOLIDAY', chk(DATE '2027-01-31', DATE '2027-02-01'));
  rec('H-E8','EDGE','window edge: 2 Jan 2027 is exactly one month after 2 Dec 2026, so it is not yet in force','OK', chk(DATE '2026-12-02', DATE '2027-01-02'));
  rec('H-E9','EDGE','window edge: one day later (3 Dec) the same holiday is inside the window','HOLIDAY', chk(DATE '2026-12-03', DATE '2027-01-02'));
  rec('H-E10','EDGE','the time of day is ignored: a Saturday at 23:59 is still Saturday','OK', chk(DATE '2026-12-12', TO_DATE('2026-12-12 23:59:59','YYYY-MM-DD HH24:MI:SS')));

  -- NULL date = today from the clock
  test_clock_pkg.set_date(DATE '2026-12-12');
  rec('H-N6','NORMAL','no date given: the function checks today (pretend date Saturday 12 Dec)','OK', fn_check_restriction);
  test_clock_pkg.set_date(DATE '2026-12-07');
  rec('H-N7','NORMAL','no date given: pretend date Monday 7 Dec','WEEKDAY', fn_check_restriction);

  -- fn_holiday_name
  rec('H-N8','NORMAL','fn_holiday_name returns the name','Boxing Day', fn_holiday_name(DATE '2026-12-26'));
  rec('H-E11','EDGE','fn_holiday_name returns NULL on an ordinary day (no error)',NULL, fn_holiday_name(DATE '2026-12-12'));

  -- vw_upcoming_holidays
  test_clock_pkg.set_date(DATE '2026-12-07');
  SELECT COUNT(*) INTO l_n FROM vw_upcoming_holidays;
  rec('H-N9','NORMAL','upcoming month from 7 Dec 2026 holds 25 Dec, 26 Dec, 1 Jan and 2 Jan = 4 holidays','4', TO_CHAR(l_n));

  -- Real clock again
  test_clock_pkg.clear_date;
  rec('H-N10','NORMAL','after clear_date the clock is the real date', TO_CHAR(TRUNC(SYSDATE),'YYYY-MM-DD'),
      TO_CHAR(test_clock_pkg.today,'YYYY-MM-DD'));
END;
/
SELECT test_id, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'H-%' ORDER BY test_seq;
