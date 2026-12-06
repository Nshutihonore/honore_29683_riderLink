-- =====================================================================
-- File      : 10_proc_complete_delivery.sql
-- Purpose   : Procedure: completes a delivery (order becomes DELIVERED) and frees the rider's capacity. The minutes parameter is IN OUT: pass NULL to have it calculated, pass a number to have it checked; the final value comes back. Does not commit.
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

CREATE OR REPLACE PROCEDURE proc_complete_delivery (
  p_order_id       IN     delivery_order.order_id%TYPE,
  p_time_taken_min IN OUT order_assignment.time_taken_min%TYPE,
  p_rider_rating   IN     order_assignment.rider_rating%TYPE DEFAULT NULL
)
IS
  l_status        delivery_order.status%TYPE;
  l_time_ordered  delivery_order.time_ordered%TYPE;
  l_assignment_id order_assignment.assignment_id%TYPE;
  l_picked_up     order_assignment.picked_up_time%TYPE;
  l_start         DATE;
  l_minutes       NUMBER;
  l_max_minutes   NUMBER;
BEGIN
  SAVEPOINT sp_complete;

  BEGIN
    IF p_order_id IS NULL THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input, 'The order is required.');
    END IF;
    IF fn_is_valid_order_code(p_order_id) = 'N' THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        '''' || p_order_id || ''' is not a valid order code (0x followed by hexadecimal digits).');
    END IF;

    BEGIN
      SELECT status, time_ordered INTO l_status, l_time_ordered
        FROM delivery_order WHERE order_id = p_order_id FOR UPDATE NOWAIT;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_order_not_found, 'Order ' || p_order_id || ' does not exist.');
    END;

    IF l_status <> dispatch_pkg.c_status_assigned THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_status,
        'Order ' || p_order_id || ' has status ' || l_status || '. Only ASSIGNED orders can be completed.');
    END IF;

    -- The latest assignment of the order is the active one.
    BEGIN
      SELECT assignment_id, picked_up_time INTO l_assignment_id, l_picked_up
        FROM order_assignment
       WHERE order_id = p_order_id
         AND assignment_id = (SELECT MAX(assignment_id) FROM order_assignment WHERE order_id = p_order_id)
         FOR UPDATE NOWAIT;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_status,
          'Order ' || p_order_id || ' is marked ASSIGNED but has no assignment row.');
    END;

    l_max_minutes := TO_NUMBER(fn_get_config('MAX_DELIVERY_MIN'));

    IF p_time_taken_min IS NULL THEN
      -- Calculate: minutes from pickup (or from order time if pickup was never recorded) until now.
      l_start := NVL(l_picked_up, l_time_ordered);
      IF l_start IS NULL THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
          'No start time is recorded for this order. Enter the minutes taken.');
      END IF;
      l_minutes := GREATEST(1, ROUND((SYSDATE - l_start) * 24 * 60));
      IF l_minutes > l_max_minutes THEN
        RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
          'The calculated time (' || l_minutes || ' min) is above the limit of ' || l_max_minutes ||
          ' min. Enter the minutes taken.');
      END IF;
      p_time_taken_min := l_minutes;                 -- the IN OUT value goes back to the caller
    ELSIF p_time_taken_min < 1 OR p_time_taken_min > l_max_minutes THEN
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'Minutes taken must be between 1 and ' || l_max_minutes || '.');
    END IF;

    UPDATE order_assignment
       SET time_taken_min = p_time_taken_min,
           rider_rating   = NVL(p_rider_rating, rider_rating)
     WHERE assignment_id = l_assignment_id;

    UPDATE delivery_order
       SET status = dispatch_pkg.c_status_delivered
     WHERE order_id = p_order_id;
  EXCEPTION
    WHEN dispatch_pkg.e_resource_busy THEN            -- ORA-00054
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_busy,
        'The order is being changed by another user. Please try again in a moment.');
    WHEN dispatch_pkg.e_check_violated THEN           -- ORA-02290 (for example a rating above 5)
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input,
        'A value is outside its allowed range (rating 1 to 5, minutes above 0).');
    WHEN VALUE_ERROR THEN                             -- ORA-06502 (for example a number too large)
      RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input, 'A number is too large or not valid.');
  END;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sp_complete;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_unexpected,
      'Unexpected error in proc_complete_delivery: ' || SQLERRM);
END proc_complete_delivery;
/
SHOW ERRORS
