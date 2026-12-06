-- =====================================================================
-- File      : 11_proc_reassign_order.sql
-- Purpose   : Procedure: moves an ASSIGNED order from its current rider to another rider as ONE unit (release, then assign). If the new rider cannot take it, everything is rolled back to the SAVEPOINT and the order stays with the first rider. Does not commit.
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

CREATE OR REPLACE PROCEDURE proc_reassign_order (
  p_order_id          IN  delivery_order.order_id%TYPE,
  p_new_rider_id      IN  rider.rider_id%TYPE,
  p_vehicle_type_id   IN  vehicle_type.vehicle_type_id%TYPE,
  p_new_assignment_id OUT order_assignment.assignment_id%TYPE
)
IS
  l_status    delivery_order.status%TYPE;
  l_old_rider rider.rider_id%TYPE;
  l_old_code  rider.rider_code%TYPE;
  l_load      PLS_INTEGER;
BEGIN
  SAVEPOINT sp_reassign;              -- all-or-nothing point for the three steps below
  p_new_assignment_id := NULL;

  BEGIN
    IF p_order_id IS NULL OR p_new_rider_id IS NULL OR p_vehicle_type_id IS NULL THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'Order, new rider and vehicle type are all required.');
    END IF;
    IF fn_is_valid_order_code(p_order_id) = 'N' THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        '''' || p_order_id || ''' is not a valid order code (0x followed by hexadecimal digits).');
    END IF;

    BEGIN
      SELECT status INTO l_status
        FROM delivery_order WHERE order_id = p_order_id FOR UPDATE NOWAIT;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_order_not_found, 'Order ' || p_order_id || ' does not exist.');
    END;

    IF l_status <> dispatch_pkg.c_status_assigned THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_status,
        'Order ' || p_order_id || ' has status ' || l_status || '. Only ASSIGNED orders can be reassigned.');
    END IF;

    SELECT oa.rider_id, r.rider_code
      INTO l_old_rider, l_old_code
      FROM order_assignment oa
      JOIN rider r ON r.rider_id = oa.rider_id
     WHERE oa.order_id = p_order_id
       AND oa.assignment_id = (SELECT MAX(assignment_id) FROM order_assignment WHERE order_id = p_order_id);

    IF l_old_rider = p_new_rider_id THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'Order ' || p_order_id || ' is already assigned to rider ' || l_old_code || '.');
    END IF;

    -- Step 1: release the first rider.        Step 2: reopen the order.        Step 3: assign the new rider.
    DELETE FROM order_assignment WHERE order_id = p_order_id AND rider_id = l_old_rider;

    UPDATE delivery_order
       SET status = dispatch_pkg.c_status_confirmed
     WHERE order_id = p_order_id;

    proc_assign_rider(
      p_order_id        => p_order_id,
      p_rider_id        => p_new_rider_id,
      p_vehicle_type_id => p_vehicle_type_id,
      p_assignment_id   => p_new_assignment_id,
      p_active_load     => l_load);
  EXCEPTION
    WHEN dispatch_pkg.e_rider_at_capacity THEN        -- user-defined exception from proc_assign_rider
      ROLLBACK TO sp_reassign;                        -- undoes steps 1 and 2: the old rider keeps the order
      p_new_assignment_id := NULL;
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_rider_at_capacity,
        'Reassignment cancelled: the new rider is at capacity. Order ' || p_order_id ||
        ' stays with rider ' || l_old_code || '.');
    WHEN NO_DATA_FOUND THEN                           -- no assignment row found for the order
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_status,
        'Order ' || p_order_id || ' is marked ASSIGNED but has no assignment row.');
    WHEN dispatch_pkg.e_resource_busy THEN            -- ORA-00054
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_busy,
        'The order is being changed by another user. Please try again in a moment.');
  END;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sp_reassign;
    p_new_assignment_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_unexpected,
      'Unexpected error in proc_reassign_order: ' || SQLERRM);
END proc_reassign_order;
/
SHOW ERRORS
