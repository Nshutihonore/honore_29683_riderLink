-- =====================================================================
-- File      : 23_test_privileges_dispatcher.sql
-- Purpose   : Run as DISPATCHER_USER (not honore_admin). Shows what a dispatcher can and cannot do: no direct DML, no fake clock, no access to the audit table, and the procedure is stopped by the weekday rule with his own user name in the log.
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

-- Connect in SQL Developer with:  user DISPATCHER_USER   password <the one you chose in script 31>   service wed_29683_honore_riderlink_db
SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
  l_rest  NUMBER;
  l_type  NUMBER;
  l_id    VARCHAR2(12);
  l_act   VARCHAR2(40);
  l_exp   VARCHAR2(40);
  l_n     NUMBER;

  PROCEDURE show (p_id VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(CASE WHEN p_exp = p_act THEN 'PASS' ELSE 'FAIL' END, 6) ||
                         'expected ' || RPAD(p_exp, 11) || ' actual ' || RPAD(p_act, 11) || p_desc);
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE('User running this script: ' || SYS_CONTEXT('USERENV', 'SESSION_USER') ||
                       '   PDB: ' || SYS_CONTEXT('USERENV', 'CON_NAME'));
  SELECT MIN(restaurant_id) INTO l_rest FROM honore_admin.restaurant;
  SELECT MIN(order_type_id) INTO l_type FROM honore_admin.order_type;

  -- 1. Direct INSERT is not allowed (no privilege)
  BEGIN
    EXECUTE IMMEDIATE 'INSERT INTO honore_admin.delivery_order (order_id, restaurant_id, order_type_id, order_date, dest_latitude, dest_longitude, status) ' ||
                      'VALUES (''0xF0099'', ' || l_rest || ', ' || l_type || ', TRUNC(SYSDATE), -1.9441, 30.0619, ''NEW'')';
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('D-1', 'direct INSERT on a table is blocked (insufficient privileges)', 'ORA-1031', l_act);

  -- 2. Direct DELETE is not allowed
  BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM honore_admin.delivery_order WHERE 1 = 0';
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('D-2', 'direct DELETE on a table is blocked', 'ORA-1031', l_act);

  -- 3. The audit table is closed
  BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM honore_admin.dml_audit_log';
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('D-3', 'the audit table cannot be read or erased (table does not exist for him)', 'ORA-942', l_act);

  -- 4. He cannot change the clock
  BEGIN
    EXECUTE IMMEDIATE 'BEGIN honore_admin.test_clock_pkg.set_date(DATE ''2026-12-12''); END;';
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('D-4', 'he cannot pretend it is a weekend (no right on test_clock_pkg)', 'ORA-6550', l_act);

  -- 5. Through the procedure the weekday rule applies (expected value computed from the rule function itself)
  l_exp := CASE honore_admin.fn_check_restriction WHEN 'WEEKDAY' THEN 'ORA-20101' WHEN 'HOLIDAY' THEN 'ORA-20102' ELSE 'OK' END;
  BEGIN
    honore_admin.proc_register_order(p_restaurant_id => l_rest, p_order_type_id => l_type,
                                     p_dest_latitude => -1.9441, p_dest_longitude => 30.0619, p_order_id => l_id);
    l_act := 'OK';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; DBMS_OUTPUT.PUT_LINE('Message shown to the user: ' || SQLERRM); END;
  show('D-5', 'proc_register_order follows the rule (denied on weekdays and holidays, allowed on a free weekend)', l_exp, l_act);

  -- 6. His own attempt is in the log under his name
  SELECT COUNT(*) INTO l_n FROM honore_admin.vw_my_dml_audit;
  show('D-6', 'his attempt is in the audit log under his own name (rows visible to him)', 'Y', CASE WHEN l_n >= 1 THEN 'Y' ELSE 'N' END);
  FOR r IN (SELECT TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS logged_ts, table_name, operation, result FROM honore_admin.vw_my_dml_audit ORDER BY log_id) LOOP
    DBMS_OUTPUT.PUT_LINE('   log: ' || r.logged_ts || ' ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ' ' || r.table_name || ' ' || r.operation || ' ' || r.result);
  END LOOP;
END;
/
