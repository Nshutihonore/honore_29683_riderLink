-- =====================================================================
-- File      : 09_cascade_tests.sql
-- Purpose   : Demonstrates the three referential rules: ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION. Every test is rolled back, so the data is unchanged.
-- Student   : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group     : Wednesday (wed)
-- Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course    : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB       : wed_29683_honore_riderlink_db
-- Run as    : honore_admin, connected to the PDB wed_29683_honore_riderlink_db
-- =====================================================================
SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK ON
SET DEFINE OFF
SET SERVEROUTPUT ON

PROMPT === A. ON DELETE CASCADE: delete an order, its assignment rows are deleted too ===
DECLARE
  v_order  delivery_order.order_id%TYPE;
  v_before NUMBER; v_after NUMBER;
BEGIN
  SELECT MIN(order_id) INTO v_order FROM order_assignment;
  SELECT COUNT(*) INTO v_before FROM order_assignment WHERE order_id = v_order;
  DELETE FROM delivery_order WHERE order_id = v_order;
  SELECT COUNT(*) INTO v_after FROM order_assignment WHERE order_id = v_order;
  DBMS_OUTPUT.PUT_LINE('Order ' || v_order || ': assignments before delete = ' || v_before || ', after delete = ' || v_after || '  (CASCADE removed them)');
  ROLLBACK;
END;
/

PROMPT === B. ON DELETE SET NULL: delete a weather value, the orders stay and weather_id becomes NULL ===
DECLARE
  v_id      weather_condition.weather_id%TYPE;
  v_orders  NUMBER; v_null_before NUMBER; v_null_after NUMBER; v_total_before NUMBER; v_total_after NUMBER;
BEGIN
  SELECT weather_id INTO v_id FROM weather_condition WHERE weather_name = 'Sandstorms';
  SELECT COUNT(*) INTO v_orders FROM delivery_order WHERE weather_id = v_id;
  SELECT COUNT(*) INTO v_null_before FROM delivery_order WHERE weather_id IS NULL;
  SELECT COUNT(*) INTO v_total_before FROM delivery_order;
  DELETE FROM weather_condition WHERE weather_id = v_id;
  SELECT COUNT(*) INTO v_null_after FROM delivery_order WHERE weather_id IS NULL;
  SELECT COUNT(*) INTO v_total_after FROM delivery_order;
  DBMS_OUTPUT.PUT_LINE('Orders with Sandstorms: ' || v_orders);
  DBMS_OUTPUT.PUT_LINE('Orders with NULL weather: before = ' || v_null_before || ', after = ' || v_null_after || '  (difference = ' || (v_null_after - v_null_before) || ')');
  DBMS_OUTPUT.PUT_LINE('Total orders: before = ' || v_total_before || ', after = ' || v_total_after || '  (no order was deleted)');
  ROLLBACK;
END;
/

PROMPT === C. NO ACTION: deleting a parent that has children is rejected ===
DECLARE
  v_id NUMBER;
BEGIN
  SELECT MIN(restaurant_id) INTO v_id FROM delivery_order;
  BEGIN
    DELETE FROM restaurant WHERE restaurant_id = v_id;
    DBMS_OUTPUT.PUT_LINE('Restaurant delete was NOT rejected (unexpected)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Restaurant ' || v_id || ' delete rejected: ' || SQLERRM);
  END;
  SELECT MIN(rider_id) INTO v_id FROM order_assignment;
  BEGIN
    DELETE FROM rider WHERE rider_id = v_id;
    DBMS_OUTPUT.PUT_LINE('Rider delete was NOT rejected (unexpected)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Rider ' || v_id || ' delete rejected: ' || SQLERRM);
  END;
  BEGIN
    DELETE FROM vehicle_type WHERE type_name = 'motorcycle';
    DBMS_OUTPUT.PUT_LINE('Vehicle type delete was NOT rejected (unexpected)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Vehicle type delete rejected: ' || SQLERRM);
  END;
  ROLLBACK;
END;
/

PROMPT === D. Audit trail protected (NO ACTION): an order that has a log entry cannot be deleted ===
DECLARE
  v_order delivery_order.order_id%TYPE; v_rider NUMBER;
BEGIN
  SELECT order_id, rider_id INTO v_order, v_rider FROM order_assignment WHERE ROWNUM = 1;
  INSERT INTO audit_log (order_id, rider_id, outcome, reason) VALUES (v_order, v_rider, 'DENIED', 'test entry');
  BEGIN
    DELETE FROM delivery_order WHERE order_id = v_order;
    DBMS_OUTPUT.PUT_LINE('Order delete was NOT rejected (unexpected)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Order ' || v_order || ' delete rejected: ' || SQLERRM);
  END;
  ROLLBACK;
END;
/

PROMPT === Data unchanged after the tests ===
SELECT (SELECT COUNT(*) FROM delivery_order) AS orders, (SELECT COUNT(*) FROM order_assignment) AS assignments,
       (SELECT COUNT(*) FROM weather_condition) AS weather_rows, (SELECT COUNT(*) FROM audit_log) AS audit_rows FROM dual;
