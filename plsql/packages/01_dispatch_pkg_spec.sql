-- =====================================================================
-- File      : 01_dispatch_pkg_spec.sql
-- Purpose   : Package specification DISPATCH_PKG: status constants, error codes, named exceptions and the two public report procedures. Compiled first because the functions and procedures use its constants and exceptions.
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

CREATE OR REPLACE PACKAGE dispatch_pkg AS
  ---------------------------------------------------------------------
  -- Order status values (typed from the column, so they follow it if the column changes).
  ---------------------------------------------------------------------
  c_status_new        CONSTANT delivery_order.status%TYPE := 'NEW';
  c_status_confirmed  CONSTANT delivery_order.status%TYPE := 'CONFIRMED';
  c_status_assigned   CONSTANT delivery_order.status%TYPE := 'ASSIGNED';
  c_status_delivered  CONSTANT delivery_order.status%TYPE := 'DELIVERED';

  ---------------------------------------------------------------------
  -- Application error numbers (the range -20000 to -20999 is reserved for them).
  ---------------------------------------------------------------------
  c_err_rider_at_capacity  CONSTANT PLS_INTEGER := -20001;
  c_err_order_not_found    CONSTANT PLS_INTEGER := -20002;
  c_err_rider_not_found    CONSTANT PLS_INTEGER := -20003;
  c_err_invalid_status     CONSTANT PLS_INTEGER := -20004;
  c_err_invalid_input      CONSTANT PLS_INTEGER := -20005;
  c_err_city_not_found     CONSTANT PLS_INTEGER := -20006;
  c_err_vehicle_not_found  CONSTANT PLS_INTEGER := -20007;
  c_err_config_missing     CONSTANT PLS_INTEGER := -20008;
  c_err_parent_missing     CONSTANT PLS_INTEGER := -20009;
  c_err_busy               CONSTANT PLS_INTEGER := -20010;
  c_err_duplicate          CONSTANT PLS_INTEGER := -20011;
  c_err_bulk_failed        CONSTANT PLS_INTEGER := -20012;
  c_err_unexpected         CONSTANT PLS_INTEGER := -20099;

  ---------------------------------------------------------------------
  -- User-defined exceptions (tied to the error numbers above) and named Oracle errors.
  ---------------------------------------------------------------------
  e_rider_at_capacity  EXCEPTION;
  PRAGMA EXCEPTION_INIT (e_rider_at_capacity, -20001);
  e_order_not_found    EXCEPTION;
  PRAGMA EXCEPTION_INIT (e_order_not_found, -20002);
  e_check_violated     EXCEPTION;          -- ORA-02290 check constraint violated
  PRAGMA EXCEPTION_INIT (e_check_violated, -2290);
  e_parent_missing     EXCEPTION;          -- ORA-02291 parent key not found
  PRAGMA EXCEPTION_INIT (e_parent_missing, -2291);
  e_resource_busy      EXCEPTION;          -- ORA-00054 row locked by another user (NOWAIT)
  PRAGMA EXCEPTION_INIT (e_resource_busy, -54);
  e_bulk_errors        EXCEPTION;          -- ORA-24381 error(s) in array DML
  PRAGMA EXCEPTION_INIT (e_bulk_errors, -24381);

  ---------------------------------------------------------------------
  -- Public subprograms
  ---------------------------------------------------------------------
  -- Writes one row per rider (all riders, or only one city) into RIDER_WORKLOAD_SNAPSHOT for today.
  -- Uses an explicit cursor, BULK COLLECT ... LIMIT and FORALL. Does not commit.
  PROCEDURE build_workload_snapshot (
    p_city_code     IN  service_city.city_code%TYPE DEFAULT NULL,
    p_rows_written  OUT PLS_INTEGER);

  -- Prints the busiest riders with DBMS_OUTPUT (explicit cursor, one row at a time).
  PROCEDURE print_workload_report (
    p_city_code  IN service_city.city_code%TYPE DEFAULT NULL,
    p_top_n      IN PLS_INTEGER DEFAULT NULL);
END dispatch_pkg;
/
SHOW ERRORS
