-- =====================================================================
-- File      : 00_drop_all.sql
-- Purpose   : OPTIONAL. Removes the Phase IV tables, views and work tables so the build can be repeated from the start. Do not run it unless you want to start over.
-- Student   : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group     : Wednesday (wed)
-- Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course    : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB       : wed_29683_honore_riderlink_db
-- Run as    : honore_admin, connected to the PDB wed_29683_honore_riderlink_db
-- =====================================================================

SET ECHO ON
SET SERVEROUTPUT ON
-- The raw staging table STG_FOOD_DELIVERY is NOT dropped, so you do not have to import the CSV again.
-- Views first, then tables (CASCADE CONSTRAINTS removes the foreign keys that point at them).
BEGIN
  FOR v IN (SELECT view_name FROM user_views WHERE view_name LIKE 'VW\_%' ESCAPE '\') LOOP
    EXECUTE IMMEDIATE 'DROP VIEW ' || v.view_name;
  END LOOP;
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG','STG_CLEAN','CLEAN_LOG')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('Phase IV objects dropped.');
END;
/
SELECT table_name FROM user_tables ORDER BY table_name;
