-- =====================================================================
-- File      : 03_fn_get_vehicle_capacity.sql
-- Purpose   : LOOKUP function: returns how many open orders a rider on a given vehicle type may carry (VEHICLE_TYPE.MAX_ACTIVE_ORDERS).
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

CREATE OR REPLACE FUNCTION fn_get_vehicle_capacity (
  p_vehicle_type_id IN vehicle_type.vehicle_type_id%TYPE
) RETURN vehicle_type.max_active_orders%TYPE
IS
  l_capacity vehicle_type.max_active_orders%TYPE;
BEGIN
  IF p_vehicle_type_id IS NULL THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input, 'The vehicle type must not be empty.');
  END IF;

  SELECT max_active_orders
    INTO l_capacity
    FROM vehicle_type
   WHERE vehicle_type_id = p_vehicle_type_id;

  RETURN l_capacity;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_vehicle_not_found,
      'Vehicle type ' || p_vehicle_type_id || ' does not exist.');
END fn_get_vehicle_capacity;
/
SHOW ERRORS
