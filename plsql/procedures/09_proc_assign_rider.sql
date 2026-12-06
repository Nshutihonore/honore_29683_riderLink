-- =====================================================================
-- File      : 09_proc_assign_rider.sql
-- Purpose   : Procedure: assigns a rider to an order if the rider is below the capacity of the chosen vehicle. Records ALLOWED or DENIED in AUDIT_LOG. Uses a SAVEPOINT and does not commit.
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

CREATE OR REPLACE PROCEDURE proc_assign_rider (
  p_order_id          IN  delivery_order.order_id%TYPE,
  p_rider_id          IN  rider.rider_id%TYPE,
  p_vehicle_type_id   IN  vehicle_type.vehicle_type_id%TYPE,
  p_assignment_id     OUT order_assignment.assignment_id%TYPE,
  p_active_load       OUT PLS_INTEGER,
  p_vehicle_condition IN  order_assignment.vehicle_condition%TYPE DEFAULT NULL
)
IS
  l_rider_code rider.rider_code%TYPE;
  l_status     delivery_order.status%TYPE;
  l_capacity   vehicle_type.max_active_orders%TYPE;
  l_load       PLS_INTEGER;
  l_condition  order_assignment.vehicle_condition%TYPE;
BEGIN
  SAVEPOINT sp_assign;                -- undo point: everything below can be cancelled as one unit
  p_assignment_id := NULL;
  p_active_load   := NULL;

  BEGIN
    IF p_order_id IS NULL OR p_rider_id IS NULL OR p_vehicle_type_id IS NULL THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'Order, rider and vehicle type are all required.');
    END IF;
    IF fn_is_valid_order_code(p_order_id) = 'N' THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        '''' || p_order_id || ''' is not a valid order code (0x followed by hexadecimal digits).');
    END IF;

    -- Lock the rider row so two dispatchers cannot both pass the capacity check for the same rider.
    BEGIN
      SELECT rider_code INTO l_rider_code
        FROM rider WHERE rider_id = p_rider_id FOR UPDATE NOWAIT;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_rider_not_found, 'Rider ' || p_rider_id || ' does not exist.');
    END;

    BEGIN
      SELECT status INTO l_status
        FROM delivery_order WHERE order_id = p_order_id FOR UPDATE NOWAIT;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_order_not_found, 'Order ' || p_order_id || ' does not exist.');
    END;

    IF l_status NOT IN (dispatch_pkg.c_status_new, dispatch_pkg.c_status_confirmed) THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_status,
        'Order ' || p_order_id || ' has status ' || l_status || '. Only NEW or CONFIRMED orders can be assigned.');
    END IF;

    l_capacity := fn_get_vehicle_capacity(p_vehicle_type_id);
    l_load     := fn_get_active_load(p_rider_id);

    IF l_load >= l_capacity THEN
      -- Keep a record of the refusal even though the caller will roll back (autonomous transaction).
      BEGIN
        proc_log_denied(p_order_id, p_rider_id, 'rider at capacity ' || l_load || '/' || l_capacity);
      EXCEPTION
        WHEN OTHERS THEN NULL;        -- a logging problem must never hide the real error below
      END;
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_rider_at_capacity,
        'Rider ' || l_rider_code || ' is at capacity (' || l_load || ' of ' || l_capacity ||
        ' open orders). Choose another rider.');
    END IF;

    l_condition := NVL(p_vehicle_condition, TO_NUMBER(fn_get_config('DEFAULT_VEHICLE_CONDITION')));

    INSERT INTO order_assignment (order_id, rider_id, vehicle_type_id, vehicle_condition, other_deliveries)
    VALUES (p_order_id, p_rider_id, p_vehicle_type_id, l_condition, l_load)
    RETURNING assignment_id INTO p_assignment_id;

    UPDATE delivery_order
       SET status = dispatch_pkg.c_status_assigned
     WHERE order_id = p_order_id;

    INSERT INTO audit_log (order_id, rider_id, outcome, reason)
    VALUES (p_order_id, p_rider_id, 'ALLOWED', 'assigned within capacity');

    p_active_load := l_load + 1;
  EXCEPTION
    WHEN dispatch_pkg.e_resource_busy THEN            -- ORA-00054
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_busy,
        'The order or the rider is being changed by another user. Please try again in a moment.');
    WHEN DUP_VAL_ON_INDEX THEN                        -- ORA-00001
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_duplicate,
        'This rider is already assigned to this order.');
    WHEN dispatch_pkg.e_check_violated THEN           -- ORA-02290
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'A value is outside its allowed range (for example vehicle condition 0 to 3).');
    WHEN dispatch_pkg.e_parent_missing THEN           -- ORA-02291
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_parent_missing,
        'The order, rider or vehicle type does not exist.');
  END;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sp_assign;            -- leave the data exactly as it was before the call
    p_assignment_id := NULL;
    p_active_load   := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;                          -- our own clear message: pass it on unchanged
    END IF;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_unexpected,
      'Unexpected error in proc_assign_rider: ' || SQLERRM);
END proc_assign_rider;
/
SHOW ERRORS
