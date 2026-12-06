-- =====================================================================
-- File      : 02_fn_get_config.sql
-- Purpose   : LOOKUP function: returns one business setting from APP_CONFIG (late threshold, maximum delivery minutes ...).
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

CREATE OR REPLACE FUNCTION fn_get_config (
  p_key IN app_config.config_key%TYPE
) RETURN app_config.config_value%TYPE
IS
  l_value app_config.config_value%TYPE;
BEGIN
  IF p_key IS NULL THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_invalid_input, 'The setting name must not be empty.');
  END IF;

  SELECT config_value
    INTO l_value
    FROM app_config
   WHERE config_key = UPPER(p_key);

  RETURN l_value;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(dispatch_pkg.c_err_config_missing,
      'The setting ''' || p_key || ''' does not exist in APP_CONFIG.');
END fn_get_config;
/
SHOW ERRORS
