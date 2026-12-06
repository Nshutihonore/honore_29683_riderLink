-- =====================================================================
-- File      : 05_fn_is_valid_order_code.sql
-- Purpose   : VALIDATION function: returns Y if a text is a possible order code (0x followed by hexadecimal digits, and short enough for the column), otherwise N. Never raises an error.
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

CREATE OR REPLACE FUNCTION fn_is_valid_order_code (
  p_code IN VARCHAR2
) RETURN VARCHAR2
IS
  -- Typed from the column: if the column is made longer or shorter later, this check follows it.
  l_code delivery_order.order_id%TYPE;
BEGIN
  IF p_code IS NULL THEN
    RETURN 'N';
  END IF;

  l_code := p_code;                       -- raises VALUE_ERROR when the text is longer than the column

  IF REGEXP_LIKE(l_code, '^0x[0-9a-fA-F]+$') THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
EXCEPTION
  WHEN VALUE_ERROR THEN                   -- too long for delivery_order.order_id
    RETURN 'N';
END fn_is_valid_order_code;
/
SHOW ERRORS
