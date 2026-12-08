-- =====================================================================
-- File      : 32_proc_search_riders.sql
-- Purpose   : Safe dynamic SQL: searches riders by city and sorts them. Shows the protections against SQL injection: input check, bind variables, a whitelist for the sort column and DBMS_ASSERT.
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

-- The only place in the project where SQL text is built at run time is the sort column (a column name cannot be a bind variable).
-- Protections, in the order they act:
--   1. the city is checked against a strict pattern (letters only),
--   2. the city value always travels as a BIND VARIABLE (USING), never inside the SQL text,
--   3. the sort column must be one of three names in a whitelist (CASE),
--   4. DBMS_ASSERT.SIMPLE_SQL_NAME checks the name once more (defence in depth).
CREATE OR REPLACE PROCEDURE proc_search_riders (
  p_city_code IN  VARCHAR2,
  p_order_by  IN  VARCHAR2 DEFAULT 'RIDER_CODE',
  p_rows      OUT SYS_REFCURSOR
)
IS
  c_err_bad_sort  CONSTANT PLS_INTEGER := -20103;
  c_err_bad_input CONSTANT PLS_INTEGER := -20104;
  l_sort VARCHAR2(30);
  l_sql  VARCHAR2(500);
BEGIN
  IF p_city_code IS NOT NULL AND NOT REGEXP_LIKE(p_city_code, '^[A-Za-z]{2,10}$') THEN
    RAISE_APPLICATION_ERROR(c_err_bad_input, 'The city code must be 2 to 10 letters. Other characters are not allowed.');
  END IF;

  l_sort := CASE UPPER(TRIM(p_order_by))
              WHEN 'RIDER_CODE' THEN 'rider_code'
              WHEN 'RIDER_ID'   THEN 'rider_id'
              WHEN 'CITY_CODE'  THEN 'city_code'
              ELSE NULL
            END;
  IF l_sort IS NULL THEN
    RAISE_APPLICATION_ERROR(c_err_bad_sort, 'Sort column not allowed. Use RIDER_CODE, RIDER_ID or CITY_CODE.');
  END IF;

  l_sql := 'SELECT rider_id, rider_code, city_code FROM rider ' ||
           'WHERE (:c1 IS NULL OR city_code = UPPER(:c2)) ' ||
           'ORDER BY ' || DBMS_ASSERT.SIMPLE_SQL_NAME(l_sort);

  OPEN p_rows FOR l_sql USING p_city_code, p_city_code;      -- values are sent as binds
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in proc_search_riders: ' || SQLERRM);
END proc_search_riders;
/
SHOW ERRORS
GRANT EXECUTE ON proc_search_riders TO riderlink_dispatcher;
