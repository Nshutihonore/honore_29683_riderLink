-- =====================================================================
-- File      : 12_test_functions.sql
-- Purpose   : Tests the five functions: normal inputs, boundary (edge) inputs and invalid inputs. Each result is stored in TEST_RESULT with the expected and the actual value.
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
  l_rider  rider.rider_id%TYPE;
  l_moto   vehicle_type.vehicle_type_id%TYPE;
  l_bike   vehicle_type.vehicle_type_id%TYPE;

  -- Small wrappers: return the result as text, or 'ORA-nnnnn' when the function raised an error.
  FUNCTION cfg (p IN VARCHAR2) RETURN VARCHAR2 IS
  BEGIN g_msg := NULL; RETURN fn_get_config(p);
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION cap (p IN NUMBER) RETURN VARCHAR2 IS
  BEGIN g_msg := NULL; RETURN TO_CHAR(fn_get_vehicle_capacity(p));
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION ld (p IN NUMBER) RETURN VARCHAR2 IS
  BEGIN g_msg := NULL; RETURN TO_CHAR(fn_get_active_load(p));
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION vld (p IN VARCHAR2) RETURN VARCHAR2 IS
  BEGIN g_msg := NULL; RETURN fn_is_valid_order_code(p);
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  FUNCTION can (p_r IN NUMBER, p_v IN NUMBER) RETURN VARCHAR2 IS
  BEGIN g_msg := NULL; RETURN fn_rider_can_accept(p_r, p_v);
  EXCEPTION WHEN OTHERS THEN g_msg := SQLERRM; RETURN 'ORA' || SQLCODE; END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  SELECT MIN(rider_id) INTO l_rider FROM rider;
  SELECT vehicle_type_id INTO l_moto FROM vehicle_type WHERE type_name = 'motorcycle';
  SELECT vehicle_type_id INTO l_bike FROM vehicle_type WHERE type_name = 'bicycle';

  -- NORMAL
  rec('F-N1','fn_get_config','NORMAL','late threshold setting is 35','35', cfg('LATE_THRESHOLD_MIN'));
  rec('F-N2','fn_get_vehicle_capacity','NORMAL','motorcycle capacity is 3','3', cap(l_moto));
  rec('F-N3','fn_get_vehicle_capacity','NORMAL','bicycle capacity is 1','1', cap(l_bike));
  rec('F-N4','fn_get_active_load','NORMAL','rider with only delivered orders has load 0','0', ld(l_rider));
  rec('F-N5','fn_is_valid_order_code','NORMAL','0x4607 is a valid order code','Y', vld('0x4607'));
  rec('F-N6','fn_rider_can_accept','NORMAL','free rider can accept on a motorcycle','Y', can(l_rider, l_moto));

  -- EDGE (boundaries of the rules)
  rec('F-E1','fn_get_config','EDGE','setting name is not case sensitive','35', cfg('late_threshold_min'));
  rec('F-E2','fn_is_valid_order_code','EDGE','0x with no digits is not valid','N', vld('0x'));
  rec('F-E3','fn_is_valid_order_code','EDGE','12 characters = exact column length is valid','Y', vld('0xABCDEF1234'));
  rec('F-E4','fn_is_valid_order_code','EDGE','13 characters = one more than the column allows','N', vld('0xABCDEF12345'));
  rec('F-E5','fn_is_valid_order_code','EDGE','lower-case hexadecimal is valid','Y', vld('0xabc'));
  rec('F-E6','fn_is_valid_order_code','EDGE','a non-hex letter (G) is not valid','N', vld('0xG1'));
  rec('F-E7','fn_rider_can_accept','EDGE','load 0 is below bicycle capacity 1, so Y','Y', can(l_rider, l_bike));

  -- INVALID
  rec('F-I1','fn_is_valid_order_code','INVALID','NULL code answers N (no error)','N', vld(NULL));
  rec('F-I2','fn_get_config','INVALID','unknown setting name','ORA-20008', cfg('NO_SUCH_KEY'));
  rec('F-I3','fn_get_config','INVALID','empty setting name','ORA-20005', cfg(NULL));
  rec('F-I4','fn_get_vehicle_capacity','INVALID','vehicle type that does not exist','ORA-20007', cap(999999));
  rec('F-I5','fn_get_vehicle_capacity','INVALID','empty vehicle type','ORA-20005', cap(NULL));
  rec('F-I6','fn_get_active_load','INVALID','rider that does not exist','ORA-20003', ld(999999));
  rec('F-I7','fn_get_active_load','INVALID','empty rider','ORA-20005', ld(NULL));
  rec('F-I8','fn_rider_can_accept','INVALID','unknown rider','ORA-20003', can(999999, l_moto));
  rec('F-I9','fn_rider_can_accept','INVALID','unknown vehicle type','ORA-20007', can(l_rider, 999999));
END;
/
SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'F-%' ORDER BY test_seq;
