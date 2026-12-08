-- =====================================================================
-- File      : 21_test_clock_pkg.sql
-- Purpose   : Package TEST_CLOCK_PKG: the one place that says what 'today' is. Normally today = SYSDATE; for testing, the administrator can set a pretend date for his own session only (so weekend and holiday behaviour can be tested on a weekday).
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

CREATE OR REPLACE PACKAGE test_clock_pkg AS
  -- Pretend that today is p_date (this session only).
  PROCEDURE set_date (p_date IN DATE);
  -- Go back to the real date.
  PROCEDURE clear_date;
  -- The date the rules use: the pretend date if one is set, otherwise today (time removed).
  FUNCTION today RETURN DATE;
END test_clock_pkg;
/
SHOW ERRORS

CREATE OR REPLACE PACKAGE BODY test_clock_pkg AS
  -- Package variables live inside one database session. Another user's session never sees this value,
  -- and EXECUTE on this package is granted to no one except the owner (see 31_security_roles_users.sql).
  g_date DATE := NULL;

  PROCEDURE set_date (p_date IN DATE) IS
  BEGIN
    g_date := TRUNC(p_date);
  END set_date;

  PROCEDURE clear_date IS
  BEGIN
    g_date := NULL;
  END clear_date;

  FUNCTION today RETURN DATE IS
  BEGIN
    RETURN TRUNC(NVL(g_date, SYSDATE));
  END today;
END test_clock_pkg;
/
SHOW ERRORS
