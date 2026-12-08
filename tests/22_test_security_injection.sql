-- =====================================================================
-- File      : 22_test_security_injection.sql
-- Purpose   : SQL injection tests: first a deliberately UNSAFE demo procedure that the attack breaks, then the safe procedure and the Phase V procedures that stop the same attacks. The unsafe demo is dropped at the end. Run as honore_admin.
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

-- Part 1: a deliberately vulnerable procedure (demo only; dropped at the end of this script).
CREATE OR REPLACE PROCEDURE proc_demo_unsafe_search (p_city IN VARCHAR2, p_count OUT NUMBER)
IS
BEGIN
  -- WRONG: the user's text is glued into the SQL statement.
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM rider WHERE city_code = ''' || p_city || '''' INTO p_count;
END;
/
SHOW ERRORS

DECLARE
  g_msg    VARCHAR2(500);
  l_city   service_city.city_code%TYPE;
  l_total  NUMBER;
  l_total_after NUMBER;
  l_in_city NUMBER;

  FUNCTION unsafe (p_city VARCHAR2) RETURN VARCHAR2 IS
    l_c NUMBER;
  BEGIN
    g_msg := NULL;
    proc_demo_unsafe_search(p_city, l_c);
    RETURN TO_CHAR(l_c);
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  -- safe search: returns the number of riders found, or ORA-nnnnn
  FUNCTION safe (p_city VARCHAR2, p_sort VARCHAR2 DEFAULT 'RIDER_CODE') RETURN VARCHAR2 IS
    l_rows   SYS_REFCURSOR;
    l_id     NUMBER;  l_code VARCHAR2(40);  l_cc VARCHAR2(20);
    l_n      PLS_INTEGER := 0;
  BEGIN
    g_msg := NULL;
    proc_search_riders(p_city, p_sort, l_rows);
    LOOP
      FETCH l_rows INTO l_id, l_code, l_cc;
      EXIT WHEN l_rows%NOTFOUND;
      l_n := l_n + 1;
    END LOOP;
    CLOSE l_rows;
    RETURN TO_CHAR(l_n);
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION assign_attack (p_order VARCHAR2) RETURN VARCHAR2 IS
    l_aid NUMBER; l_load PLS_INTEGER;
  BEGIN
    g_msg := NULL;
    proc_assign_rider(p_order_id => p_order, p_rider_id => 1, p_vehicle_type_id => 1, p_assignment_id => l_aid, p_active_load => l_load);
    RETURN 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  SELECT MIN(city_code) INTO l_city FROM rider;
  SELECT COUNT(*) INTO l_total FROM rider;
  SELECT COUNT(*) INTO l_in_city FROM rider WHERE city_code = l_city;

  -- normal use
  rec('S-N1','proc_search_riders','NORMAL','safe search for one city returns that city''s riders only', TO_CHAR(l_in_city), safe(l_city));
  rec('S-N2','proc_search_riders','NORMAL','safe search accepts a whitelisted sort column (CITY_CODE)', TO_CHAR(l_in_city), safe(l_city, 'CITY_CODE'));
  rec('S-N3','proc_search_riders','NORMAL','lower-case city is accepted and gives the same rows', TO_CHAR(l_in_city), safe(LOWER(l_city)));

  -- the attack on the UNSAFE demo: it works, which is the problem we avoid
  rec('S-E1','proc_demo_unsafe_search','EDGE','DEMO: the payload  X'' OR ''1''=''1  makes the UNSAFE procedure return EVERY rider', TO_CHAR(l_total),
      unsafe('X'' OR ''1''=''1'));

  -- the same attacks on the SAFE code: they fail
  rec('S-I1','proc_search_riders','INVALID','same payload  X'' OR ''1''=''1  is rejected by the safe procedure','ORA-20104', safe('X'' OR ''1''=''1'));
  rec('S-I2','proc_search_riders','INVALID','comment payload  '||l_city||'''--  is rejected','ORA-20104', safe(l_city || '''--'));
  rec('S-I3','proc_search_riders','INVALID','UNION payload is rejected','ORA-20104',
      safe('X'' UNION SELECT rider_id, rider_code, city_code FROM rider--'));
  rec('S-I4','proc_search_riders','INVALID','injection through the sort column  rider_id,(SELECT 1/0 FROM dual)  is rejected by the whitelist','ORA-20103',
      safe(l_city, 'rider_id,(SELECT 1/0 FROM dual)'));
  rec('S-I5','proc_search_riders','INVALID','sort column that is not in the whitelist is rejected','ORA-20103', safe(l_city, 'time_taken_min'));
  rec('S-I6','proc_assign_rider','INVALID','payload in the order code is rejected before any SQL runs (ORA-20005)','ORA-20005',
      assign_attack('0x1'' OR ''1''=''1'));

  -- nothing was damaged
  SELECT COUNT(*) INTO l_total_after FROM rider;
  rec('S-I7','database','INVALID','after all attacks the RIDER table still has the same number of rows', TO_CHAR(l_total), TO_CHAR(l_total_after));
END;
/

DROP PROCEDURE proc_demo_unsafe_search;

SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'S-%' ORDER BY test_seq;
