-- =====================================================================
-- File      : 15_test_transactions.sql
-- Purpose   : Proves transaction control: SAVEPOINT and ROLLBACK TO, a full ROLLBACK, a reassignment that fails part-way and leaves the data unchanged, a successful reassignment, and a failed call that changes nothing.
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
  g_msg    VARCHAR2(500);
  l_rest   restaurant.restaurant_id%TYPE;
  l_otype  order_type.order_type_id%TYPE;
  l_r1     rider.rider_id%TYPE;
  l_r2     rider.rider_id%TYPE;
  l_moto   vehicle_type.vehicle_type_id%TYPE;
  l_bike   vehicle_type.vehicle_type_id%TYPE;
  l_oa delivery_order.order_id%TYPE;  l_ob delivery_order.order_id%TYPE;  l_oc delivery_order.order_id%TYPE;
  l_id delivery_order.order_id%TYPE;
  l_res    VARCHAR2(100);
  l_before VARCHAR2(200);
  l_after  VARCHAR2(200);
  l_n_before NUMBER;
  l_n_mid    NUMBER;
  l_n_after  NUMBER;

  FUNCTION new_order RETURN VARCHAR2 IS
    l_new delivery_order.order_id%TYPE;
  BEGIN
    proc_register_order(p_restaurant_id => l_rest, p_order_type_id => l_otype,
                        p_dest_latitude => -1.9441, p_dest_longitude => 30.0619, p_order_id => l_new);
    COMMIT;
    RETURN l_new;
  END;

  FUNCTION asg (p_order VARCHAR2, p_rider NUMBER, p_veh NUMBER) RETURN VARCHAR2 IS
    l_aid order_assignment.assignment_id%TYPE;  l_load PLS_INTEGER;
  BEGIN
    g_msg := NULL;
    proc_assign_rider(p_order_id => p_order, p_rider_id => p_rider, p_vehicle_type_id => p_veh,
                      p_assignment_id => l_aid, p_active_load => l_load);
    COMMIT;
    RETURN 'OK:' || l_load;
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION comp (p_order VARCHAR2, p_min NUMBER, p_rating NUMBER DEFAULT NULL) RETURN VARCHAR2 IS
    l_min order_assignment.time_taken_min%TYPE := p_min;
  BEGIN
    g_msg := NULL;
    proc_complete_delivery(p_order_id => p_order, p_time_taken_min => l_min, p_rider_rating => p_rating);
    COMMIT;
    RETURN 'OK:' || l_min;
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION rea (p_order VARCHAR2, p_rider NUMBER, p_veh NUMBER) RETURN VARCHAR2 IS
    l_aid order_assignment.assignment_id%TYPE;
  BEGIN
    g_msg := NULL;
    proc_reassign_order(p_order_id => p_order, p_new_rider_id => p_rider, p_vehicle_type_id => p_veh,
                        p_new_assignment_id => l_aid);
    COMMIT;
    RETURN 'OK';
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  -- One text line that describes everything a failed call must not change:
  -- status | rider of the (latest) assignment | number of assignments | load of rider 1 | load of rider 2
  FUNCTION state (p_order VARCHAR2) RETURN VARCHAR2 IS
    l_status delivery_order.status%TYPE;
    l_rider  VARCHAR2(20);
    l_cnt    NUMBER;
  BEGIN
    SELECT status INTO l_status FROM delivery_order WHERE order_id = p_order;
    SELECT NVL(TO_CHAR(MAX(rider_id)), 'none'), COUNT(*) INTO l_rider, l_cnt FROM order_assignment WHERE order_id = p_order;
    RETURN l_status || '|' || l_rider || '|' || l_cnt || '|' || fn_get_active_load(l_r1) || '|' || fn_get_active_load(l_r2);
  END;

  FUNCTION denied_cnt (p_order VARCHAR2) RETURN NUMBER IS l_n NUMBER;
  BEGIN SELECT COUNT(*) INTO l_n FROM audit_log WHERE order_id = p_order AND outcome = 'DENIED'; RETURN l_n; END;

  FUNCTION marker_orders RETURN NUMBER IS l_n NUMBER;
  BEGIN SELECT COUNT(*) INTO l_n FROM delivery_order WHERE dest_latitude = -1.9441 AND dest_longitude = 30.0619; RETURN l_n; END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, 'TRANSACTION', p_desc, p_exp, p_act, g_msg); END;
BEGIN
  proc_test_cleanup;
  SELECT MIN(restaurant_id) INTO l_rest  FROM restaurant;
  SELECT MIN(order_type_id) INTO l_otype FROM order_type;
  SELECT MIN(rider_id)      INTO l_r1    FROM rider;
  SELECT MIN(rider_id)      INTO l_r2    FROM rider WHERE rider_id > l_r1;
  SELECT vehicle_type_id INTO l_moto FROM vehicle_type WHERE type_name = 'motorcycle';
  SELECT vehicle_type_id INTO l_bike FROM vehicle_type WHERE type_name = 'bicycle';

  ---------------------------------------------------------------- T-1 SAVEPOINT / ROLLBACK TO
  l_oc := new_order;
  SAVEPOINT s_test;
  UPDATE delivery_order SET status = 'CONFIRMED' WHERE order_id = l_oc;
  g_msg := 'status inside the transaction is ' || state(l_oc);
  ROLLBACK TO s_test;
  g_msg := NULL;
  rec('T-1','SAVEPOINT / ROLLBACK TO','a change after a SAVEPOINT is undone by ROLLBACK TO; the order is NEW again','NEW|none|0|0|0', state(l_oc));

  ---------------------------------------------------------------- T-2 full ROLLBACK of an uncommitted registration
  l_n_before := marker_orders;
  proc_register_order(p_restaurant_id => l_rest, p_order_type_id => l_otype,
                      p_dest_latitude => -1.9441, p_dest_longitude => 30.0619, p_order_id => l_id);
  l_n_mid := marker_orders;
  ROLLBACK;
  l_n_after := marker_orders;
  rec('T-2a','ROLLBACK','before ROLLBACK the new order is visible in this session (count +1)', TO_CHAR(l_n_before + 1), TO_CHAR(l_n_mid));
  rec('T-2b','ROLLBACK','after ROLLBACK the new order is gone (count back to the start)', TO_CHAR(l_n_before), TO_CHAR(l_n_after));

  ---------------------------------------------------------------- T-3 reassignment that fails part-way
  l_oa := new_order;   l_ob := new_order;
  l_res := asg(l_oa, l_r1, l_moto);     -- rider 1 carries order A (motorcycle, capacity 3)
  l_res := asg(l_ob, l_r2, l_bike);     -- rider 2 carries order B (bicycle, capacity 1) = full
  l_before := state(l_oa);
  rec('T-3a','proc_reassign_order','set-up: order A is ASSIGNED to rider 1; rider 1 has load 1 and rider 2 load 1','ASSIGNED|' || l_r1 || '|1|1|1', l_before);
  l_res := rea(l_oa, l_r2, l_bike);     -- steps 1 and 2 run, step 3 is refused: rider 2 is at capacity
  rec('T-3b','proc_reassign_order','reassigning A to the full rider fails with ORA-20001','ORA-20001', l_res);
  l_after := state(l_oa);
  rec('T-3c','proc_reassign_order','after the failure everything is exactly as before (status, rider, assignments, both loads)', l_before, l_after);
  rec('T-3d','proc_log_denied','the refusal is still in AUDIT_LOG although the reassignment was rolled back','1', TO_CHAR(denied_cnt(l_oa)));

  ---------------------------------------------------------------- T-4 reassignment that succeeds as one unit
  l_res := comp(l_ob, 10);              -- rider 2 finishes order B and is free
  l_res := rea(l_oa, l_r2, l_bike);
  rec('T-4a','proc_reassign_order','rider 2 is free: reassignment succeeds','OK', l_res);
  rec('T-4b','proc_reassign_order','order A now ASSIGNED to rider 2, one assignment, rider 1 load 0, rider 2 load 1','ASSIGNED|' || l_r2 || '|1|0|1', state(l_oa));

  ---------------------------------------------------------------- T-5 failed assign and failed complete change nothing
  l_before := state(l_oc);
  l_res := asg(l_oc, l_r1, 999999);     -- the rider and order are locked first, then the vehicle type is found missing
  rec('T-5a','proc_assign_rider','invalid vehicle type fails with ORA-20007','ORA-20007', l_res);
  rec('T-5b','proc_assign_rider','after the failure the order and both riders are unchanged', l_before, state(l_oc));

  l_before := state(l_oa);
  l_res := comp(l_oa, 25, 6);           -- rating 6 is not allowed
  rec('T-5c','proc_complete_delivery','rating 6 fails with ORA-20005','ORA-20005', l_res);
  rec('T-5d','proc_complete_delivery','after the failure the order is still ASSIGNED and unchanged', l_before, state(l_oa));
  l_res := comp(l_oa, 25);
  rec('T-5e','proc_complete_delivery','same order completed correctly afterwards','OK:25', l_res);
END;
/
SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'T-%' ORDER BY test_seq;
