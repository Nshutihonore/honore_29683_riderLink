-- =====================================================================
-- File      : 12_dispatch_pkg_body.sql
-- Purpose   : Package body DISPATCH_PKG: workload snapshot (explicit cursor + BULK COLLECT + FORALL), workload report (explicit cursor), and two PRIVATE helpers (check_city_exists, format_line) that other users cannot call.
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

CREATE OR REPLACE PACKAGE BODY dispatch_pkg AS

  ---------------------------------------------------------------------
  -- PRIVATE subprograms: not in the specification, so no user outside the package can call them.
  ---------------------------------------------------------------------

  -- Makes sure the city exists and returns it in capitals (city codes are stored in capitals).
  FUNCTION check_city_exists (p_city_code IN service_city.city_code%TYPE)
    RETURN service_city.city_code%TYPE
  IS
    l_city service_city.city_code%TYPE;
  BEGIN
    IF p_city_code IS NULL THEN
      RETURN NULL;                    -- NULL means 'all cities'
    END IF;

    SELECT city_code INTO l_city
      FROM service_city
     WHERE city_code = UPPER(p_city_code);
    RETURN l_city;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(c_err_city_not_found, 'City ''' || p_city_code || ''' does not exist.');
  END check_city_exists;

  -- Builds one aligned text line of the report.
  FUNCTION format_line (
    p_rank       IN PLS_INTEGER,
    p_rider_code IN rider.rider_code%TYPE,
    p_city_code  IN rider.city_code%TYPE,
    p_active     IN PLS_INTEGER,
    p_delivered  IN PLS_INTEGER,
    p_avg_min    IN NUMBER
  ) RETURN VARCHAR2
  IS
  BEGIN
    RETURN RPAD(p_rank, 6) || RPAD(p_rider_code, 20) || RPAD(p_city_code, 8) ||
           LPAD(p_active, 8) || LPAD(p_delivered, 12) ||
           LPAD(NVL(TO_CHAR(p_avg_min, 'FM990.00'), '-'), 12);
  END format_line;

  ---------------------------------------------------------------------
  -- PUBLIC: build_workload_snapshot  (explicit cursor + BULK COLLECT LIMIT + FORALL)
  ---------------------------------------------------------------------
  PROCEDURE build_workload_snapshot (
    p_city_code     IN  service_city.city_code%TYPE DEFAULT NULL,
    p_rows_written  OUT PLS_INTEGER)
  IS
    -- Explicit cursor with a parameter: the same query serves all cities or one city.
    CURSOR cur_rider_load (cp_city IN service_city.city_code%TYPE) IS
      SELECT r.rider_id,
             COUNT(CASE WHEN o.status = c_status_assigned  THEN 1 END) AS active_orders,
             COUNT(CASE WHEN o.status = c_status_delivered THEN 1 END) AS delivered_orders,
             ROUND(AVG(oa.time_taken_min), 2)                          AS avg_minutes
        FROM rider r
        LEFT JOIN order_assignment oa ON oa.rider_id = r.rider_id
        LEFT JOIN delivery_order   o  ON o.order_id  = oa.order_id
       WHERE cp_city IS NULL OR r.city_code = cp_city
       GROUP BY r.rider_id
       ORDER BY r.rider_id;

    TYPE t_load_tab IS TABLE OF cur_rider_load%ROWTYPE;
    l_rows          t_load_tab;
    l_city          service_city.city_code%TYPE;
    l_batch_size    PLS_INTEGER;
    l_snapshot_date DATE := TRUNC(SYSDATE);
  BEGIN
    p_rows_written := 0;
    l_city         := check_city_exists(p_city_code);                      -- private helper
    l_batch_size   := TO_NUMBER(fn_get_config('SNAPSHOT_BATCH_SIZE'));     -- setting, not a hard-coded number

    -- Run it again the same day: replace the earlier rows instead of failing on the unique key.
    DELETE FROM rider_workload_snapshot
     WHERE snapshot_date = l_snapshot_date
       AND rider_id IN (SELECT rider_id FROM rider WHERE l_city IS NULL OR city_code = l_city);

    OPEN cur_rider_load(l_city);
    LOOP
      FETCH cur_rider_load BULK COLLECT INTO l_rows LIMIT l_batch_size;   -- many rows per fetch
      EXIT WHEN l_rows.COUNT = 0;

      FORALL i IN 1 .. l_rows.COUNT SAVE EXCEPTIONS                       -- one insert call for the whole batch
        INSERT INTO rider_workload_snapshot
          (snapshot_date, rider_id, active_orders, delivered_orders, avg_minutes)
        VALUES
          (l_snapshot_date, l_rows(i).rider_id, l_rows(i).active_orders,
           l_rows(i).delivered_orders, l_rows(i).avg_minutes);

      p_rows_written := p_rows_written + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_rider_load;
  EXCEPTION
    WHEN e_bulk_errors THEN                                               -- ORA-24381
      IF cur_rider_load%ISOPEN THEN CLOSE cur_rider_load; END IF;
      p_rows_written := 0;
      RAISE_APPLICATION_ERROR(c_err_bulk_failed,
        SQL%BULK_EXCEPTIONS.COUNT || ' row(s) could not be written to the workload snapshot. First error: ORA-' ||
        SQL%BULK_EXCEPTIONS(1).ERROR_CODE);
    WHEN OTHERS THEN
      IF cur_rider_load%ISOPEN THEN CLOSE cur_rider_load; END IF;
      p_rows_written := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(c_err_unexpected, 'Unexpected error in build_workload_snapshot: ' || SQLERRM);
  END build_workload_snapshot;

  ---------------------------------------------------------------------
  -- PUBLIC: print_workload_report  (explicit cursor, one row at a time)
  ---------------------------------------------------------------------
  PROCEDURE print_workload_report (
    p_city_code  IN service_city.city_code%TYPE DEFAULT NULL,
    p_top_n      IN PLS_INTEGER DEFAULT NULL)
  IS
    CURSOR cur_report (cp_city IN service_city.city_code%TYPE) IS
      SELECT r.rider_code, r.city_code,
             COUNT(CASE WHEN o.status = c_status_assigned  THEN 1 END) AS active_orders,
             COUNT(CASE WHEN o.status = c_status_delivered THEN 1 END) AS delivered_orders,
             ROUND(AVG(oa.time_taken_min), 2)                          AS avg_minutes
        FROM rider r
        LEFT JOIN order_assignment oa ON oa.rider_id = r.rider_id
        LEFT JOIN delivery_order   o  ON o.order_id  = oa.order_id
       WHERE cp_city IS NULL OR r.city_code = cp_city
       GROUP BY r.rider_code, r.city_code
       ORDER BY delivered_orders DESC, r.rider_code;

    r_line   cur_report%ROWTYPE;
    l_city   service_city.city_code%TYPE;
    l_top_n  PLS_INTEGER;
  BEGIN
    l_city  := check_city_exists(p_city_code);
    l_top_n := NVL(p_top_n, TO_NUMBER(fn_get_config('REPORT_TOP_N')));
    IF l_top_n < 0 THEN
      RAISE_APPLICATION_ERROR(c_err_invalid_input, 'The number of riders to print cannot be negative.');
    END IF;

    DBMS_OUTPUT.PUT_LINE(RPAD('Rank', 6) || RPAD('Rider', 20) || RPAD('City', 8) ||
                         LPAD('Active', 8) || LPAD('Delivered', 12) || LPAD('Avg min', 12));
    OPEN cur_report(l_city);
    LOOP
      FETCH cur_report INTO r_line;
      EXIT WHEN cur_report%NOTFOUND OR cur_report%ROWCOUNT > l_top_n;
      DBMS_OUTPUT.PUT_LINE(format_line(cur_report%ROWCOUNT, r_line.rider_code, r_line.city_code,
                                       r_line.active_orders, r_line.delivered_orders, r_line.avg_minutes));
    END LOOP;
    CLOSE cur_report;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_report%ISOPEN THEN CLOSE cur_report; END IF;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(c_err_unexpected, 'Unexpected error in print_workload_report: ' || SQLERRM);
  END print_workload_report;

END dispatch_pkg;
/
SHOW ERRORS
