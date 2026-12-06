-- =====================================================================
-- File      : 08_proc_register_order.sql
-- Purpose   : Procedure: registers a new food-delivery order (status NEW) and returns its generated order code in an OUT parameter. Does not commit.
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

CREATE OR REPLACE PROCEDURE proc_register_order (
  p_restaurant_id  IN  delivery_order.restaurant_id%TYPE,
  p_order_type_id  IN  delivery_order.order_type_id%TYPE,
  p_dest_latitude  IN  delivery_order.dest_latitude%TYPE,
  p_dest_longitude IN  delivery_order.dest_longitude%TYPE,
  p_area_type_id   IN  delivery_order.area_type_id%TYPE DEFAULT NULL,
  p_weather_id     IN  delivery_order.weather_id%TYPE   DEFAULT NULL,
  p_traffic_id     IN  delivery_order.traffic_id%TYPE   DEFAULT NULL,
  p_is_festival    IN  delivery_order.is_festival%TYPE  DEFAULT 'N',
  p_order_id       OUT delivery_order.order_id%TYPE
)
IS
  l_now DATE := SYSDATE;
BEGIN
  p_order_id := NULL;

  IF p_restaurant_id IS NULL OR p_order_type_id IS NULL
     OR p_dest_latitude IS NULL OR p_dest_longitude IS NULL THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
      'Restaurant, order type and delivery coordinates are required.');
  END IF;

  -- New codes have the same shape as the loaded ones: 0x + hexadecimal.
  p_order_id := '0x' || TO_CHAR(seq_order_id.NEXTVAL, 'FMXXXXXXXXXX');

  INSERT INTO delivery_order
    (order_id, restaurant_id, order_type_id, area_type_id, weather_id, traffic_id,
     order_date, time_ordered, dest_latitude, dest_longitude, is_festival, status)
  VALUES
    (p_order_id, p_restaurant_id, p_order_type_id, p_area_type_id, p_weather_id, p_traffic_id,
     TRUNC(l_now), l_now, p_dest_latitude, p_dest_longitude, p_is_festival, dispatch_pkg.c_status_new);
EXCEPTION
  WHEN dispatch_pkg.e_parent_missing THEN          -- ORA-02291
    p_order_id := NULL;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_parent_missing,
      'The restaurant, order type, area, weather or traffic you chose does not exist.');
  WHEN dispatch_pkg.e_check_violated THEN          -- ORA-02290
    p_order_id := NULL;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
      'A value is outside its allowed range (latitude -90 to 90, longitude -180 to 180, festival Y or N).');
  WHEN DUP_VAL_ON_INDEX THEN                       -- ORA-00001
    p_order_id := NULL;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_duplicate,
      'This order code already exists. Please try again.');
  WHEN OTHERS THEN
    p_order_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                                       -- our own clear message: pass it on unchanged
    END IF;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_unexpected,
      'Unexpected error in proc_register_order: ' || SQLERRM);
END proc_register_order;
/
SHOW ERRORS
