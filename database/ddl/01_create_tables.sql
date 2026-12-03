-- =====================================================================
-- File      : 01_create_tables.sql
-- Purpose   : Creates the 11 tables in the data tablespace, parent tables first. NOT NULL and DEFAULT are declared here; the other constraints are added in 02_constraints.sql.
-- Student   : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group     : Wednesday (wed)
-- Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course    : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB       : wed_29683_honore_riderlink_db
-- Run as    : honore_admin, connected to the PDB wed_29683_honore_riderlink_db
-- =====================================================================
SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK ON
SET DEFINE OFF

-- Naming: NOT NULL constraints are named nn_<table>_<column>, so no system-generated (SYS_C...) names appear.
-- Identity columns: Oracle generates the surrogate key, so inserts must not supply it.

-- 1. SERVICE_CITY: Stores the cities where riders work.
CREATE TABLE service_city (
  city_code          VARCHAR2(10) CONSTRAINT nn_service_city_city_code NOT NULL,
  city_name          VARCHAR2(40)
) TABLESPACE riderlink_data;

-- 2. VEHICLE_TYPE: Stores the kinds of vehicle and the number of open orders a rider on that vehicle may hold.
CREATE TABLE vehicle_type (
  vehicle_type_id    NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_vehicle_type_vehicle_type_id NOT NULL,
  type_name          VARCHAR2(20) CONSTRAINT nn_vehicle_type_type_name NOT NULL,
  max_active_orders  NUMBER(2) CONSTRAINT nn_vehicle_type_max_active_orders NOT NULL
) TABLESPACE riderlink_data;

-- 3. RESTAURANT: Stores each restaurant.
CREATE TABLE restaurant (
  restaurant_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_restaurant_restaurant_id NOT NULL,
  latitude           NUMBER(9,6) CONSTRAINT nn_restaurant_latitude NOT NULL,
  longitude          NUMBER(9,6) CONSTRAINT nn_restaurant_longitude NOT NULL
) TABLESPACE riderlink_data;

-- 4. AREA_TYPE: Lookup of the kind of area an order was delivered in (raw column City: Metropolitan, Urban, Semi-Urban).
CREATE TABLE area_type (
  area_type_id       NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_area_type_area_type_id NOT NULL,
  area_name          VARCHAR2(20) CONSTRAINT nn_area_type_area_name NOT NULL
) TABLESPACE riderlink_data;

-- 5. WEATHER_CONDITION: Lookup of the weather at order time (Sunny, Cloudy, Fog, Stormy, Windy, Sandstorms).
CREATE TABLE weather_condition (
  weather_id         NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_weather_condition_weather_id NOT NULL,
  weather_name       VARCHAR2(20) CONSTRAINT nn_weather_condition_weather_name NOT NULL
) TABLESPACE riderlink_data;

-- 6. TRAFFIC_LEVEL: Lookup of the road traffic level at order time (Low, Medium, High, Jam).
CREATE TABLE traffic_level (
  traffic_id         NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_traffic_level_traffic_id NOT NULL,
  level_name         VARCHAR2(20) CONSTRAINT nn_traffic_level_level_name NOT NULL
) TABLESPACE riderlink_data;

-- 7. ORDER_TYPE: Lookup of what kind of food was ordered (Snack, Meal, Drinks, Buffet).
CREATE TABLE order_type (
  order_type_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_order_type_order_type_id NOT NULL,
  type_name          VARCHAR2(20) CONSTRAINT nn_order_type_type_name NOT NULL
) TABLESPACE riderlink_data;

-- 8. RIDER: Stores each delivery rider, identified in the raw data by a rider code such as INDORES13DEL02.
CREATE TABLE rider (
  rider_id           NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_rider_rider_id NOT NULL,
  rider_code         VARCHAR2(30) CONSTRAINT nn_rider_rider_code NOT NULL,
  city_code          VARCHAR2(10) CONSTRAINT nn_rider_city_code NOT NULL
) TABLESPACE riderlink_data;

-- 9. DELIVERY_ORDER: Stores one food-delivery order, one row for each row of the raw file: when it was placed, where it goes, and the conditions at that time.
CREATE TABLE delivery_order (
  order_id           VARCHAR2(12) CONSTRAINT nn_delivery_order_order_id NOT NULL,
  restaurant_id      NUMBER(10) CONSTRAINT nn_delivery_order_restaurant_id NOT NULL,
  order_type_id      NUMBER(10) CONSTRAINT nn_delivery_order_order_type_id NOT NULL,
  area_type_id       NUMBER(10),
  weather_id         NUMBER(10),
  traffic_id         NUMBER(10),
  order_date         DATE CONSTRAINT nn_delivery_order_order_date NOT NULL,
  time_ordered       DATE,
  dest_latitude      NUMBER(9,6) CONSTRAINT nn_delivery_order_dest_latitude NOT NULL,
  dest_longitude     NUMBER(9,6) CONSTRAINT nn_delivery_order_dest_longitude NOT NULL,
  is_festival        CHAR(1) DEFAULT 'N',
  status             VARCHAR2(10) DEFAULT 'NEW' CONSTRAINT nn_delivery_order_status NOT NULL
) TABLESPACE riderlink_data;

-- 10. ORDER_ASSIGNMENT: Junction table.
CREATE TABLE order_assignment (
  assignment_id      NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_order_assignment_assignment_id NOT NULL,
  order_id           VARCHAR2(12) CONSTRAINT nn_order_assignment_order_id NOT NULL,
  rider_id           NUMBER(10) CONSTRAINT nn_order_assignment_rider_id NOT NULL,
  vehicle_type_id    NUMBER(10) CONSTRAINT nn_order_assignment_vehicle_type_id NOT NULL,
  vehicle_condition  NUMBER(1) CONSTRAINT nn_order_assignment_vehicle_condition NOT NULL,
  rider_age          NUMBER(3),
  rider_rating       NUMBER(2,1),
  picked_up_time     DATE,
  other_deliveries   NUMBER(1) DEFAULT 0,
  time_taken_min     NUMBER(3)
) TABLESPACE riderlink_data;

-- 11. AUDIT_LOG: Records every attempt to assign a rider to an order and whether it was allowed or denied.
CREATE TABLE audit_log (
  log_id             NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_audit_log_log_id NOT NULL,
  order_id           VARCHAR2(12) CONSTRAINT nn_audit_log_order_id NOT NULL,
  rider_id           NUMBER(10) CONSTRAINT nn_audit_log_rider_id NOT NULL,
  outcome            VARCHAR2(10) CONSTRAINT nn_audit_log_outcome NOT NULL,
  reason             VARCHAR2(100),
  logged_at          TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_logged_at NOT NULL
) TABLESPACE riderlink_data;

SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG') ORDER BY table_name;
