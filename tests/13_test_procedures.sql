-- =====================================================================
-- File      : 13_test_procedures.sql
-- Purpose   : Tests proc_register_order, proc_assign_rider, proc_complete_delivery and proc_reassign_order (input checks) with normal, edge and invalid inputs. Test orders use the marker point -1.9441, 30.0619 and are removed by test 16.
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
  l_o1 delivery_order.order_id%TYPE;  l_o2 delivery_order.order_id%TYPE;
  l_o3 delivery_order.order_id%TYPE;  l_o4 delivery_order.order_id%TYPE;
  l_o5 delivery_order.order_id%TYPE;  l_o6 delivery_order.order_id%TYPE;
  l_res VARCHAR2(100);

  -- Registers a test order and COMMITS it (the audit entry of a refused assignment is written by a separate
  -- transaction, which can only see committed orders; in real use the dispatcher's order is already saved).
  FUNCTION new_order RETURN VARCHAR2 IS
    l_id delivery_order.order_id%TYPE;
  BEGIN
    proc_register_order(p_restaurant_id => l_rest, p_order_type_id => l_otype,
                        p_dest_latitude => -1.9441, p_dest_longitude => 30.0619, p_order_id => l_id);
    COMMIT;
    RETURN l_id;
  END;

  -- register with free values (used for the invalid-input tests); returns the code or 'ORA-nnnnn'
  FUNCTION reg (p_rest NUMBER, p_type NUMBER, p_lat NUMBER, p_lon NUMBER, p_fest VARCHAR2) RETURN VARCHAR2 IS
    l_id delivery_order.order_id%TYPE;
  BEGIN
    g_msg := NULL;
    proc_register_order(p_restaurant_id => p_rest, p_order_type_id => p_type, p_dest_latitude => p_lat,
                        p_dest_longitude => p_lon, p_is_festival => p_fest, p_order_id => l_id);
    ROLLBACK;                                  -- these two are only for testing, never keep them
    RETURN 'OK';
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION asg (p_order VARCHAR2, p_rider NUMBER, p_veh NUMBER) RETURN VARCHAR2 IS
    l_aid order_assignment.assignment_id%TYPE;  l_load PLS_INTEGER;
  BEGIN
    g_msg := NULL;
    proc_assign_rider(p_order_id => p_order, p_rider_id => p_rider, p_vehicle_type_id => p_veh,
                      p_assignment_id => l_aid, p_active_load => l_load);
    COMMIT;
    RETURN 'OK:' || l_load;
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  -- p_min goes in through the IN OUT parameter and the value that comes back is shown after 'OK:'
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

  FUNCTION status_of (p_order VARCHAR2) RETURN VARCHAR2 IS l_s delivery_order.status%TYPE;
  BEGIN SELECT status INTO l_s FROM delivery_order WHERE order_id = p_order; RETURN l_s; END;

  FUNCTION asg_cnt (p_order VARCHAR2) RETURN NUMBER IS l_n NUMBER;
  BEGIN SELECT COUNT(*) INTO l_n FROM order_assignment WHERE order_id = p_order; RETURN l_n; END;

  FUNCTION audit_cnt (p_order VARCHAR2, p_outcome VARCHAR2) RETURN NUMBER IS l_n NUMBER;
  BEGIN SELECT COUNT(*) INTO l_n FROM audit_log WHERE order_id = p_order AND outcome = p_outcome; RETURN l_n; END;

  FUNCTION rating_of (p_order VARCHAR2) RETURN VARCHAR2 IS l_r VARCHAR2(10);
  BEGIN SELECT TO_CHAR(MAX(rider_rating)) INTO l_r FROM order_assignment WHERE order_id = p_order; RETURN l_r; END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  proc_test_cleanup;
  SELECT MIN(restaurant_id) INTO l_rest  FROM restaurant;
  SELECT MIN(order_type_id) INTO l_otype FROM order_type;
  SELECT MIN(rider_id)      INTO l_r1    FROM rider;
  SELECT MIN(rider_id)      INTO l_r2    FROM rider WHERE rider_id > l_r1;
  SELECT vehicle_type_id INTO l_moto FROM vehicle_type WHERE type_name = 'motorcycle';
  SELECT vehicle_type_id INTO l_bike FROM vehicle_type WHERE type_name = 'bicycle';

  ------------------------------------------------------------ NORMAL
  l_o1 := new_order;
  rec('P-N1','proc_register_order','NORMAL','valid order: code is valid and status is NEW','Y|NEW',
      fn_is_valid_order_code(l_o1) || '|' || status_of(l_o1));

  l_res := asg(l_o1, l_r1, l_moto);
  rec('P-N2','proc_assign_rider','NORMAL','assign to a free rider: load 1, order ASSIGNED, one ALLOWED audit row','OK:1|ASSIGNED|1',
      l_res || '|' || status_of(l_o1) || '|' || audit_cnt(l_o1, 'ALLOWED'));

  l_res := comp(l_o1, NULL);
  rec('P-N3','proc_complete_delivery','NORMAL','minutes left NULL: calculated (at least 1) and returned in the IN OUT parameter; order DELIVERED','OK:1|DELIVERED',
      l_res || '|' || status_of(l_o1));

  l_o2 := new_order;
  l_res := asg(l_o2, l_r1, l_moto);
  rec('P-N4','proc_assign_rider','NORMAL','after delivery the rider is free again: load is 1, not 2','OK:1', l_res);
  l_res := comp(l_o2, 30, 4.5);
  rec('P-N5','proc_complete_delivery','NORMAL','minutes 30 and rating 4.5 are stored','OK:30|4.5|DELIVERED',
      l_res || '|' || rating_of(l_o2) || '|' || status_of(l_o2));

  ------------------------------------------------------------ EDGE
  l_o3 := new_order;
  l_res := asg(l_o3, l_r2, l_bike);
  rec('P-E1','proc_assign_rider','EDGE','bicycle capacity is 1: the first order is accepted','OK:1', l_res);

  l_o4 := new_order;
  l_res := asg(l_o4, l_r2, l_bike);
  rec('P-E2','proc_assign_rider','EDGE','second order for the same bicycle rider: refused (load = capacity)','ORA-20001', l_res);
  rec('P-E3','proc_assign_rider','EDGE','refused order stays NEW with no assignment','NEW|0', status_of(l_o4) || '|' || asg_cnt(l_o4));
  rec('P-E4','proc_log_denied','EDGE','the refusal is recorded in AUDIT_LOG (survives the rollback)','1', TO_CHAR(audit_cnt(l_o4, 'DENIED')));
  g_msg := NULL;
  rec('P-E5','fn_rider_can_accept','EDGE','rider at exactly capacity answers N','N', fn_rider_can_accept(l_r2, l_bike));

  rec('P-E6','proc_complete_delivery','EDGE','0 minutes is below the minimum','ORA-20005', comp(l_o3, 0));
  rec('P-E7','proc_complete_delivery','EDGE','negative minutes','ORA-20005', comp(l_o3, -5));
  rec('P-E8','proc_complete_delivery','EDGE','181 minutes is above the limit of 180','ORA-20005', comp(l_o3, 181));
  rec('P-E9','proc_complete_delivery','EDGE','180 minutes is exactly the limit and is accepted','OK:180', comp(l_o3, 180));

  l_res := asg(l_o4, l_r2, l_bike);
  rec('P-E10','proc_assign_rider','EDGE','after the first order is delivered the same rider can take the next one','OK:1', l_res);
  rec('P-E11','proc_complete_delivery','EDGE','1 minute is exactly the minimum and is accepted','OK:1', comp(l_o4, 1));

  ------------------------------------------------------------ INVALID: proc_register_order
  rec('P-I1','proc_register_order','INVALID','restaurant does not exist','ORA-20009', reg(999999, l_otype, -1.9441, 30.0619, 'N'));
  rec('P-I2','proc_register_order','INVALID','restaurant is NULL','ORA-20005', reg(NULL, l_otype, -1.9441, 30.0619, 'N'));
  rec('P-I3','proc_register_order','INVALID','latitude 91 is out of range','ORA-20005', reg(l_rest, l_otype, 91, 30.0619, 'N'));
  rec('P-I4','proc_register_order','INVALID','festival flag X is not Y or N','ORA-20005', reg(l_rest, l_otype, -1.9441, 30.0619, 'X'));
  rec('P-I5','proc_register_order','INVALID','order type does not exist','ORA-20009', reg(l_rest, 999999, -1.9441, 30.0619, 'N'));

  ------------------------------------------------------------ INVALID: proc_assign_rider
  l_o5 := new_order;
  l_o6 := new_order;
  rec('P-I6','proc_assign_rider','INVALID','order code is valid but the order does not exist','ORA-20002', asg('0xFFFFFFFFF', l_r1, l_moto));
  rec('P-I7','proc_assign_rider','INVALID','order code has the wrong format','ORA-20005', asg('ABC', l_r1, l_moto));
  rec('P-I8','proc_assign_rider','INVALID','rider does not exist','ORA-20003', asg(l_o6, 999999, l_moto));
  rec('P-I9','proc_assign_rider','INVALID','vehicle type does not exist','ORA-20007', asg(l_o6, l_r1, 999999));
  rec('P-I10','proc_assign_rider','INVALID','rider is NULL','ORA-20005', asg(l_o6, NULL, l_moto));
  rec('P-I11','proc_assign_rider','INVALID','failed calls changed nothing: order still NEW, no assignment','NEW|0', status_of(l_o6) || '|' || asg_cnt(l_o6));
  l_res := asg(l_o5, l_r1, l_moto);          -- set-up for the next test (o5 becomes ASSIGNED)
  rec('P-I12','proc_assign_rider','INVALID','order already ASSIGNED cannot be assigned again','ORA-20004', asg(l_o5, l_r1, l_moto));
  rec('P-I13','proc_assign_rider','INVALID','order already DELIVERED cannot be assigned','ORA-20004', asg(l_o1, l_r1, l_moto));

  ------------------------------------------------------------ INVALID: proc_complete_delivery
  rec('P-I14','proc_complete_delivery','INVALID','order is NEW, not ASSIGNED','ORA-20004', comp(l_o6, 10));
  rec('P-I15','proc_complete_delivery','INVALID','order does not exist','ORA-20002', comp('0xFFFFFFFFF', 10));
  rec('P-I16','proc_complete_delivery','INVALID','rating 6 is above the maximum 5','ORA-20005', comp(l_o5, 10, 6));
  rec('P-I17','proc_complete_delivery','INVALID','after the failed call the order is still ASSIGNED','ASSIGNED', status_of(l_o5));
  rec('P-I18','proc_complete_delivery','INVALID','order is NULL','ORA-20005', comp(NULL, 10));
  rec('P-I19','proc_complete_delivery','INVALID','order code has the wrong format','ORA-20005', comp('ABC', 10));

  ------------------------------------------------------------ INVALID: proc_reassign_order
  rec('P-I20','proc_reassign_order','INVALID','order does not exist','ORA-20002', rea('0xFFFFFFFFF', l_r2, l_bike));
  rec('P-I21','proc_reassign_order','INVALID','order is NEW, not ASSIGNED','ORA-20004', rea(l_o6, l_r2, l_bike));
  rec('P-I22','proc_reassign_order','INVALID','order is already with that rider','ORA-20005', rea(l_o5, l_r1, l_moto));

  rec('P-N6','proc_complete_delivery','NORMAL','last open test order completed with 20 minutes','OK:20', comp(l_o5, 20));
END;
/
SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'P-%' ORDER BY test_seq;
