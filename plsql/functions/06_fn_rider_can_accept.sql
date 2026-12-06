-- =====================================================================
-- File      : 06_fn_rider_can_accept.sql
-- Purpose   : VALIDATION function: returns Y if a rider on the given vehicle type is below capacity and can take one more order, otherwise N.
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

CREATE OR REPLACE FUNCTION fn_rider_can_accept (
  p_rider_id        IN rider.rider_id%TYPE,
  p_vehicle_type_id IN vehicle_type.vehicle_type_id%TYPE
) RETURN VARCHAR2
IS
  l_load     PLS_INTEGER;
  l_capacity vehicle_type.max_active_orders%TYPE;
BEGIN
  -- Both functions raise a clear application error for unknown or empty arguments; it passes through unchanged.
  l_load     := fn_get_active_load(p_rider_id);
  l_capacity := fn_get_vehicle_capacity(p_vehicle_type_id);

  IF l_load < l_capacity THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
END fn_rider_can_accept;
/
SHOW ERRORS
