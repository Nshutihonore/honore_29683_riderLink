-- =====================================================================
-- File      : 05_staging_load.sql
-- Purpose   : Creates the staging table (all columns text) and checks the raw load done with the SQL Developer Import Data wizard.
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

-- STEP 1 (run this script section first): create the staging table. Every column is VARCHAR2 so that no raw row can be rejected.
CREATE TABLE stg_food_delivery (
  id                           VARCHAR2(100),
  delivery_person_id           VARCHAR2(100),
  delivery_person_age          VARCHAR2(100),
  delivery_person_ratings      VARCHAR2(100),
  restaurant_latitude          VARCHAR2(100),
  restaurant_longitude         VARCHAR2(100),
  delivery_location_latitude   VARCHAR2(100),
  delivery_location_longitude  VARCHAR2(100),
  order_date                   VARCHAR2(100),
  time_orderd                  VARCHAR2(100),
  time_order_picked            VARCHAR2(100),
  weatherconditions            VARCHAR2(100),
  road_traffic_density         VARCHAR2(100),
  vehicle_condition            VARCHAR2(100),
  type_of_order                VARCHAR2(100),
  type_of_vehicle              VARCHAR2(100),
  multiple_deliveries          VARCHAR2(100),
  festival                     VARCHAR2(100),
  city                         VARCHAR2(100),
  time_taken_min               VARCHAR2(100)
) TABLESPACE riderlink_data;

-- STEP 2 (done by hand, with the wizard): load data/raw/train_sample.csv into STG_FOOD_DELIVERY.
--   Right-click STG_FOOD_DELIVERY in the Connections panel -> Import Data... -> choose train_sample.csv
--   Format: CSV, Header = ON, Delimiter = comma, Line terminator: leave on default (the file has Windows line ends)
--   Column mapping: the first 19 columns match by name. The last one, Time_taken(min), must be mapped to TIME_TAKEN_MIN.
--   Do NOT trim, do not change types. Finish, then run the checks below.
--   (SQL*Loader or an external table would also work; the wizard is used here. If the wizard fails, run 05b_staging_inserts.sql instead.)

-- STEP 3: checks after the load.
SELECT COUNT(*) AS rows_loaded FROM stg_food_delivery;              -- expect 3236
SELECT COUNT(DISTINCT id) AS distinct_order_ids FROM stg_food_delivery;
SELECT COUNT(*) AS rows_with_nan_somewhere FROM stg_food_delivery
WHERE 'NaN' IN (TRIM(delivery_person_age), TRIM(delivery_person_ratings), TRIM(time_orderd), TRIM(weatherconditions),
                TRIM(road_traffic_density), TRIM(multiple_deliveries), TRIM(festival), TRIM(city));
SELECT COUNT(*) AS rows_with_extra_spaces FROM stg_food_delivery WHERE id <> TRIM(id);
SELECT id, delivery_person_id, order_date, time_orderd, weatherconditions, city, time_taken_min FROM stg_food_delivery FETCH FIRST 5 ROWS ONLY;
