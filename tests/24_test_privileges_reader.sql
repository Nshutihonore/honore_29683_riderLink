-- =====================================================================
-- File      : 24_test_privileges_reader.sql
-- Purpose   : Run as READER_USER. Shows that a user with the reader role can read the reporting views and nothing else.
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

-- Connect in SQL Developer with:  user READER_USER   password <the one you chose in script 31>   service wed_29683_honore_riderlink_db
SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
  l_act VARCHAR2(40);
  l_n   NUMBER;

  PROCEDURE show (p_id VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(CASE WHEN p_exp = p_act THEN 'PASS' ELSE 'FAIL' END, 6) ||
                         'expected ' || RPAD(p_exp, 10) || ' actual ' || RPAD(p_act, 10) || p_desc);
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE('User running this script: ' || SYS_CONTEXT('USERENV', 'SESSION_USER') ||
                       '   PDB: ' || SYS_CONTEXT('USERENV', 'CON_NAME'));

  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM honore_admin.vw_city_workload' INTO l_n;
    l_act := 'OK';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('U-1', 'reader can read a reporting view', 'OK', l_act);

  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM honore_admin.rider' INTO l_n;
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('U-2', 'reader cannot read a base table', 'ORA-942', l_act);

  BEGIN
    EXECUTE IMMEDIATE 'INSERT INTO honore_admin.rider (rider_code, city_code) VALUES (''ZZZRES01DEL01'', ''ZZZ'')';
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('U-3', 'reader cannot INSERT', 'ORA-942', l_act);

  BEGIN
    EXECUTE IMMEDIATE 'BEGIN honore_admin.proc_register_order(1, 1, -1.9441, 30.0619, p_order_id => :o); END;' USING OUT l_act;
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('U-4', 'reader cannot run a business procedure', 'ORA-6550', l_act);

  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM honore_admin.dml_audit_log' INTO l_n;
    l_act := 'NO ERROR';
  EXCEPTION WHEN OTHERS THEN l_act := 'ORA' || SQLCODE; END;
  show('U-5', 'reader cannot read the audit table', 'ORA-942', l_act);
END;
/
