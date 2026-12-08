-- =====================================================================
-- File      : 21_test_rule_triggers.sql
-- Purpose   : Tests the triggers on all four protected tables: INSERT/UPDATE/DELETE denied on weekdays and holidays, INSERT allowed on weekends, clear message, and that every attempt is in DML_AUDIT_LOG with the user name. The date is simulated with the test clock.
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
  g_msg     VARCHAR2(500);
  l_rest    restaurant.restaurant_id%TYPE;
  l_otype   order_type.order_type_id%TYPE;
  l_start   TIMESTAMP;
  l_att     PLS_INTEGER := 0;                -- DML statements tried
  l_den     PLS_INTEGER := 0;                -- of them, denied by the rule
  l_msg_ok  VARCHAR2(3);
  l_n       NUMBER;

  -- Runs one DML statement; returns OK or ORA-nnnnn and remembers the message. Counts attempts and denials.
  FUNCTION dml (p_sql VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    g_msg := NULL;
    l_att := l_att + 1;
    EXECUTE IMMEDIATE p_sql;
    RETURN 'OK';
  EXCEPTION WHEN OTHERS THEN
    g_msg := SQLERRM;
    IF SQLCODE IN (-20101, -20102) THEN l_den := l_den + 1; END IF;
    RETURN 'ORA' || SQLCODE;
  END;

  -- INSERT of a test order (marker delivery point -1.9441, 30.0619 = central Kigali); the code is chosen by the test
  FUNCTION ins (p_id VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    RETURN 'INSERT INTO delivery_order (order_id, restaurant_id, order_type_id, order_date, time_ordered, dest_latitude, dest_longitude, status) ' ||
           'VALUES (''' || p_id || ''', ' || l_rest || ', ' || l_otype || ', TRUNC(SYSDATE), SYSDATE, -1.9441, 30.0619, ''NEW'')';
  END;

  FUNCTION cnt (p_id VARCHAR2) RETURN NUMBER IS
    l_c NUMBER;
  BEGIN g_msg := NULL; SELECT COUNT(*) INTO l_c FROM delivery_order WHERE order_id = p_id; RETURN l_c; END;

  FUNCTION status_of (p_id VARCHAR2) RETURN VARCHAR2 IS
    l_s delivery_order.status%TYPE;
  BEGIN g_msg := NULL; SELECT status INTO l_s FROM delivery_order WHERE order_id = p_id; RETURN l_s; END;

  PROCEDURE clock (p_date DATE) IS
  BEGIN test_clock_pkg.set_date(p_date); END;

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_cat VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN proc_test_record(p_id, p_sub, p_cat, p_desc, p_exp, p_act, g_msg); END;
BEGIN
  SELECT MIN(restaurant_id) INTO l_rest  FROM restaurant;
  SELECT MIN(order_type_id) INTO l_otype FROM order_type;

  -- start clean (a Saturday, so the clean-up DELETE is allowed), then mark the start of the audit window
  clock(DATE '2026-12-12');
  proc_test_cleanup;
  l_start := SYSTIMESTAMP;

  --------------------------------------------------------------------- weekend: allowed
  clock(DATE '2026-12-12');                                   -- Saturday
  rec('R-N1','trg_delivery_order_rule','NORMAL','INSERT on a Saturday is allowed','OK', dml(ins('0xF0001')));
  rec('R-N2','trg_delivery_order_rule','NORMAL','UPDATE on a Saturday is allowed','OK',
      dml('UPDATE delivery_order SET status = ''CONFIRMED'' WHERE order_id = ''0xF0001'''));

  --------------------------------------------------------------------- weekday: denied
  clock(DATE '2026-12-07');                                   -- Monday
  rec('R-I1','trg_delivery_order_rule','INVALID','INSERT on a Monday is denied (ORA-20101)','ORA-20101', dml(ins('0xF0002')));
  rec('R-I2','trg_delivery_order_rule','INVALID','UPDATE on a Monday is denied (ORA-20101)','ORA-20101',
      dml('UPDATE delivery_order SET status = ''DELIVERED'' WHERE order_id = ''0xF0001'''));
  rec('R-I3','trg_delivery_order_rule','INVALID','the denied UPDATE changed nothing (status is still CONFIRMED)','CONFIRMED', status_of('0xF0001'));
  rec('R-I4','trg_delivery_order_rule','INVALID','DELETE on a Monday is denied (ORA-20101)','ORA-20101',
      dml('DELETE FROM delivery_order WHERE order_id = ''0xF0001'''));
  l_msg_ok := CASE WHEN g_msg LIKE '%DELETE on DELIVERY_ORDER is not allowed on weekdays (Monday to Friday)%'
                    AND g_msg LIKE '%Mon 07-Dec-2026%' AND g_msg LIKE '%try again on Saturday or Sunday%' THEN 'Y' ELSE 'N' END;
  rec('R-I5','trg_delivery_order_rule','INVALID','the error message names the operation, the table, the rule, the date and what to do','Y', l_msg_ok);
  rec('R-I6','trg_delivery_order_rule','INVALID','the denied DELETE removed nothing (the test order still exists)','1', TO_CHAR(cnt('0xF0001')));
  rec('R-I7','trg_delivery_order_rule','INVALID','the denied INSERT created nothing','0', TO_CHAR(cnt('0xF0002')));

  --------------------------------------------------------------------- week boundaries
  clock(DATE '2026-12-11');                                   -- Friday
  rec('R-E1','trg_delivery_order_rule','EDGE','Friday (last weekday): INSERT denied','ORA-20101', dml(ins('0xF0003')));
  clock(DATE '2026-12-12');                                   -- Saturday
  rec('R-E2','trg_delivery_order_rule','EDGE','Saturday (first weekend day): INSERT allowed','OK', dml(ins('0xF0003')));
  clock(DATE '2026-12-13');                                   -- Sunday
  rec('R-E3','trg_delivery_order_rule','EDGE','Sunday: INSERT allowed','OK', dml(ins('0xF0004')));
  clock(DATE '2026-12-14');                                   -- Monday
  rec('R-E4','trg_delivery_order_rule','EDGE','Monday after the weekend: INSERT denied','ORA-20101', dml(ins('0xF0005')));

  --------------------------------------------------------------------- holidays
  clock(DATE '2026-12-26');                                   -- Saturday, Boxing Day
  rec('R-I8','trg_delivery_order_rule','INVALID','INSERT on a holiday that falls on a Saturday is denied (ORA-20102)','ORA-20102', dml(ins('0xF0005')));
  l_msg_ok := CASE WHEN g_msg LIKE '%not allowed on public holidays%' AND g_msg LIKE '%Boxing Day%' THEN 'Y' ELSE 'N' END;
  rec('R-I9','trg_delivery_order_rule','INVALID','the holiday message says it is a public holiday and names it','Y', l_msg_ok);
  clock(DATE '2026-12-25');                                   -- Friday, Christmas
  rec('R-E5','trg_delivery_order_rule','EDGE','holiday on a weekday is denied as a HOLIDAY (ORA-20102), not as a weekday','ORA-20102', dml(ins('0xF0005')));
  clock(DATE '2026-12-27');                                   -- Sunday after the holiday
  rec('R-E6','trg_delivery_order_rule','EDGE','the Sunday after the holiday is allowed again','OK', dml(ins('0xF0005')));

  --------------------------------------------------------------------- the other three protected tables
  clock(DATE '2026-12-07');                                   -- Monday
  rec('R-I10','trg_rider_rule','INVALID','RIDER: INSERT on a Monday is denied (the rule is checked before any data check)','ORA-20101',
      dml('INSERT INTO rider (rider_code, city_code) VALUES (''ZZZRES01DEL01'', ''ZZZ'')'));
  rec('R-I11','trg_rider_rule','INVALID','RIDER: UPDATE on a Monday is denied even when no row would change','ORA-20101',
      dml('UPDATE rider SET rider_code = rider_code WHERE 1 = 0'));
  rec('R-I12','trg_restaurant_rule','INVALID','RESTAURANT: UPDATE on a Monday is denied','ORA-20101',
      dml('UPDATE restaurant SET latitude = latitude WHERE 1 = 0'));
  rec('R-I13','trg_order_assignment_rule','INVALID','ORDER_ASSIGNMENT: DELETE on a Monday is denied','ORA-20101',
      dml('DELETE FROM order_assignment WHERE 1 = 0'));
  clock(DATE '2026-12-12');                                   -- Saturday
  rec('R-N3','trg_rider_rule','NORMAL','RIDER: statement on a Saturday is allowed','OK', dml('UPDATE rider SET rider_code = rider_code WHERE 1 = 0'));
  rec('R-N4','trg_restaurant_rule','NORMAL','RESTAURANT: statement on a Saturday is allowed','OK', dml('UPDATE restaurant SET latitude = latitude WHERE 1 = 0'));
  rec('R-N5','trg_order_assignment_rule','NORMAL','ORDER_ASSIGNMENT: statement on a Saturday is allowed','OK', dml('UPDATE order_assignment SET vehicle_condition = vehicle_condition WHERE 1 = 0'));

  --------------------------------------------------------------------- the audit log
  SELECT COUNT(*) INTO l_n FROM dml_audit_log WHERE logged_at >= l_start;
  rec('R-A1','dml_audit_log','NORMAL','every attempt, allowed or denied, has exactly one audit row (rows = statements tried)', TO_CHAR(l_att), TO_CHAR(l_n));
  SELECT COUNT(*) INTO l_n FROM dml_audit_log WHERE logged_at >= l_start AND result = 'DENIED';
  rec('R-A2','dml_audit_log','NORMAL','the number of DENIED rows equals the number of denied statements', TO_CHAR(l_den), TO_CHAR(l_n));
  SELECT COUNT(*) INTO l_n FROM dml_audit_log WHERE logged_at >= l_start AND db_user <> SYS_CONTEXT('USERENV','SESSION_USER');
  rec('R-A3','dml_audit_log','NORMAL','every audit row carries the user name (no row with another or empty user)','0', TO_CHAR(l_n));
  SELECT MIN(rows_affected) INTO l_n FROM dml_audit_log
   WHERE logged_at >= l_start AND table_name = 'DELIVERY_ORDER' AND operation = 'INSERT' AND result = 'ALLOWED';
  rec('R-A4','dml_audit_log','NORMAL','the compound trigger records how many rows an allowed INSERT changed','1', TO_CHAR(l_n));
  ROLLBACK;                                                   -- the user's own transaction is cancelled ...
  SELECT COUNT(*) INTO l_n FROM dml_audit_log WHERE logged_at >= l_start;
  rec('R-A5','dml_audit_log','EDGE','... and the audit rows are still there after ROLLBACK (autonomous transaction)', TO_CHAR(l_att), TO_CHAR(l_n));

  --------------------------------------------------------------------- clean up (Saturday so DELETE is allowed)
  clock(DATE '2026-12-12');
  proc_test_cleanup;
  test_clock_pkg.clear_date;
END;
/
SELECT test_id, subprogram, category, description, expected, actual, status
  FROM test_result WHERE test_id LIKE 'R-%' ORDER BY test_seq;
