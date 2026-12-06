-- =====================================================================
-- File      : 04_fn_get_active_load.sql
-- Purpose   : CALCULATION function: counts the open (status ASSIGNED) orders a rider carries now. Called by proc_assign_rider and by fn_rider_can_accept.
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

CREATE OR REPLACE FUNCTION fn_get_active_load (
  p_rider_id IN rider.rider_id%TYPE
) RETURN PLS_INTEGER
IS
  l_rider_count PLS_INTEGER;
  l_load        PLS_INTEGER;
BEGIN
  IF p_rider_id IS NULL THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input, 'The rider must not be empty.');
  END IF;

  -- A COUNT never raises NO_DATA_FOUND, so first check that the rider exists.
  SELECT COUNT(*) INTO l_rider_count FROM rider WHERE rider_id = p_rider_id;
  IF l_rider_count = 0 THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_rider_not_found,
      'Rider ' || p_rider_id || ' does not exist.');
  END IF;

  SELECT COUNT(*)
    INTO l_load
    FROM order_assignment oa
    JOIN delivery_order   o ON o.order_id = oa.order_id
   WHERE oa.rider_id = p_rider_id
     AND o.status    = dispatch_pkg.c_status_assigned;

  RETURN l_load;
END fn_get_active_load;
/
SHOW ERRORS
