-- =====================================================================
-- File      : 14_test_package.sql
-- Purpose   : Tests the package DISPATCH_PKG: the bulk workload snapshot (cursor + BULK COLLECT + FORALL), the workload report, invalid inputs, and that the private helpers cannot be called from outside.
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
  g_msg     VARCHAR2(500);
  l_r1      rider.rider_id%TYPE;
  l_city    service_city.city_code%TYPE;
  l_total   NUMBER;
  l_in_city NUMBER;

  FUNCTION build (p_city VARCHAR2) RETURN VARCHAR2 IS
    l_rows PLS_INTEGER;
  BEGIN
    g_msg := NULL;
    dispatch_pkg.build_workload_snapshot(p_city_code => p_city, p_rows_written => l_rows);
    RETURN 'OK:' || l_rows;
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION report (p_city VARCHAR2, p_top PLS_INTEGER) RETURN VARCHAR2 IS
  BEGIN
    g_msg := NULL;
    dispatch_pkg.print_workload_report(p_city_code => p_city, p_top_n => p_top);
    RETURN 'OK';
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION snap_rows RETURN NUMBER IS l_n NUMBER;
  BEGIN SELECT COUNT(*) INTO l_n FROM rider_workload_snapshot WHERE snapshot_date = TRUNC(SYSDATE); RETURN l_n; END;

  FUNCTION try_private RETURN VARCHAR2 IS
  BEGIN
    g_msg := NULL;
    -- Dynamic SQL, because a direct call would stop this whole script from compiling.
    EXECUTE IMMEDIATE 'BEGIN DBMS_OUTPUT.PUT_LINE(dispatch_pkg.format_line(1, ''a'', ''b'', 1, 1, 1)); END;';
    RETURN 'CALLED';
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  proc_test_cleanup;
  SELECT MIN(rider_id) INTO l_r1 FROM rider;
  SELECT city_code INTO l_city FROM rider WHERE rider_id = l_r1;
  SELECT COUNT(*) INTO l_total FROM rider;
  SELECT COUNT(*) INTO l_in_city FROM rider WHERE city_code = l_city;

  -- NORMAL
  rec('K-N1','dispatch_pkg.build_workload_snapshot','NORMAL','all cities: one row per rider is written','OK:' || l_total, build(NULL));
  rec('K-N2','dispatch_pkg.build_workload_snapshot','NORMAL','one city: one row per rider of that city','OK:' || l_in_city, build(l_city));
  DBMS_OUTPUT.PUT_LINE('--- report for city ' || l_city || ' (top 3) ---');
  rec('K-N3','dispatch_pkg.print_workload_report','NORMAL','report for one city, top 3 riders','OK', report(l_city, 3));

  -- EDGE
  rec('K-E1','dispatch_pkg.build_workload_snapshot','EDGE','after the one-city run the table still has exactly one row per rider (no doubles)', TO_CHAR(l_total), TO_CHAR(snap_rows));
  rec('K-E2','dispatch_pkg.build_workload_snapshot','EDGE','city code in lower case is accepted','OK:' || l_in_city, build(LOWER(l_city)));
  rec('K-E3','dispatch_pkg.print_workload_report','EDGE','top 0 prints only the heading and no error','OK', report(l_city, 0));
  DBMS_OUTPUT.PUT_LINE('--- report, all cities, default number of riders (setting REPORT_TOP_N) ---');
  rec('K-E4','dispatch_pkg.print_workload_report','EDGE','no city and no number: uses the setting REPORT_TOP_N','OK', report(NULL, NULL));

  -- INVALID
  rec('K-I1','dispatch_pkg.build_workload_snapshot','INVALID','city does not exist','ORA-20006', build('ZZZ'));
  rec('K-I2','dispatch_pkg.build_workload_snapshot','INVALID','failed call changed nothing in the snapshot table', TO_CHAR(l_total), TO_CHAR(snap_rows));
  rec('K-I3','dispatch_pkg.print_workload_report','INVALID','city does not exist','ORA-20006', report('ZZZ', 5));
  rec('K-I4','dispatch_pkg.print_workload_report','INVALID','negative number of riders','ORA-20005', report(l_city, -1));
  rec('K-I5','dispatch_pkg.format_line (private)','INVALID','private helper cannot be called from outside the package','ORA-6550', try_private);
END;
/
SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'K-%' ORDER BY test_seq;
