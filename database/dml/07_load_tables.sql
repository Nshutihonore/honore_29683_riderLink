-- =====================================================================
-- File      : 07_load_tables.sql
-- Purpose   : Moves the cleaned rows from STG_CLEAN into the 11 tables, parent tables first, so every foreign key finds its parent. All constraints stay ENABLED.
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

-- Constraints are never disabled: parents are loaded first, so every foreign key is satisfied at insert time.
-- AUDIT_LOG stays empty here; it is filled by the capacity trigger in a later phase.

-- 1. SERVICE_CITY (parent of RIDER). City names are my reading of the codes (assumption); unknown codes stay NULL.
INSERT INTO service_city (city_code, city_name)
SELECT DISTINCT city_code,
       CASE city_code
         WHEN 'INDO' THEN 'Indore'
         WHEN 'BANG' THEN 'Bengaluru'
         WHEN 'MUM' THEN 'Mumbai'
         WHEN 'COIMB' THEN 'Coimbatore'
         WHEN 'HYD' THEN 'Hyderabad'
         WHEN 'CHEN' THEN 'Chennai'
         WHEN 'KOC' THEN 'Kochi'
         WHEN 'PUNE' THEN 'Pune'
         WHEN 'JAP' THEN 'Jaipur'
         WHEN 'LUDH' THEN 'Ludhiana'
         WHEN 'RANCHI' THEN 'Ranchi'
         WHEN 'KNP' THEN 'Kanpur'
         WHEN 'SUR' THEN 'Surat'
         WHEN 'VAD' THEN 'Vadodara'
         WHEN 'AGR' THEN 'Agra'
         WHEN 'ALH' THEN 'Prayagraj'
         WHEN 'AURG' THEN 'Aurangabad'
         WHEN 'GOA' THEN 'Goa'
         WHEN 'KOL' THEN 'Kolkata'
         WHEN 'MYS' THEN 'Mysuru'
         WHEN 'BHP' THEN 'Bhopal'
         WHEN 'DEH' THEN 'Dehradun'
       END
FROM stg_clean WHERE city_code IS NOT NULL ORDER BY 1;

-- 2. VEHICLE_TYPE with the capacity design values (not in the raw file).
INSERT INTO vehicle_type (type_name, max_active_orders) VALUES ('motorcycle', 3);
INSERT INTO vehicle_type (type_name, max_active_orders) VALUES ('scooter', 2);
INSERT INTO vehicle_type (type_name, max_active_orders) VALUES ('electric_scooter', 2);
INSERT INTO vehicle_type (type_name, max_active_orders) VALUES ('bicycle', 1);

-- 3. Lookup tables, from the distinct cleaned values.
INSERT INTO area_type (area_name)         SELECT DISTINCT city FROM stg_clean WHERE city IS NOT NULL ORDER BY 1;
INSERT INTO weather_condition (weather_name) SELECT DISTINCT weatherconditions FROM stg_clean WHERE weatherconditions IS NOT NULL ORDER BY 1;
INSERT INTO traffic_level (level_name)    SELECT DISTINCT road_traffic_density FROM stg_clean WHERE road_traffic_density IS NOT NULL ORDER BY 1;
INSERT INTO order_type (type_name)        SELECT DISTINCT type_of_order FROM stg_clean WHERE type_of_order IS NOT NULL ORDER BY 1;

-- 4. RESTAURANT: one row per distinct location.
INSERT INTO restaurant (latitude, longitude)
SELECT DISTINCT rest_lat_n, rest_lon_n FROM stg_clean ORDER BY 1, 2;

-- 5. RIDER (needs SERVICE_CITY).
INSERT INTO rider (rider_code, city_code)
SELECT DISTINCT delivery_person_id, city_code FROM stg_clean ORDER BY 1;

-- 6. DELIVERY_ORDER (needs RESTAURANT and the lookups). Raw rows are finished deliveries, so status = DELIVERED.
INSERT INTO delivery_order (order_id, restaurant_id, order_type_id, area_type_id, weather_id, traffic_id,
                            order_date, time_ordered, dest_latitude, dest_longitude, is_festival, status)
SELECT s.id, r.restaurant_id, ot.order_type_id, a.area_type_id, w.weather_id, t.traffic_id,
       s.order_date_d, s.time_ordered_dt, s.dest_lat_n, s.dest_lon_n, s.is_festival, 'DELIVERED'
FROM stg_clean s
JOIN restaurant r             ON r.latitude = s.rest_lat_n AND r.longitude = s.rest_lon_n
JOIN order_type ot            ON ot.type_name = s.type_of_order
LEFT JOIN area_type a         ON a.area_name = s.city
LEFT JOIN weather_condition w ON w.weather_name = s.weatherconditions
LEFT JOIN traffic_level t     ON t.level_name = s.road_traffic_density;

-- 7. ORDER_ASSIGNMENT (needs DELIVERY_ORDER, RIDER, VEHICLE_TYPE).
INSERT INTO order_assignment (order_id, rider_id, vehicle_type_id, vehicle_condition, rider_age, rider_rating,
                              picked_up_time, other_deliveries, time_taken_min)
SELECT s.id, rd.rider_id, vt.vehicle_type_id, s.vehicle_condition_n, s.age_n, s.rating_n,
       s.picked_up_dt, s.other_deliveries_n, s.time_taken_n
FROM stg_clean s
JOIN rider rd        ON rd.rider_code = s.delivery_person_id
JOIN vehicle_type vt ON vt.type_name = s.type_of_vehicle;

COMMIT;

-- 8. Optimizer statistics, so execution plans are realistic.
BEGIN DBMS_STATS.GATHER_SCHEMA_STATS(USER, cascade => TRUE); END;
/

-- Row counts of every table.
SELECT 'service_city' AS table_name, COUNT(*) AS row_count FROM service_city
UNION ALL
SELECT 'vehicle_type' AS table_name, COUNT(*) AS row_count FROM vehicle_type
UNION ALL
SELECT 'restaurant' AS table_name, COUNT(*) AS row_count FROM restaurant
UNION ALL
SELECT 'area_type' AS table_name, COUNT(*) AS row_count FROM area_type
UNION ALL
SELECT 'weather_condition' AS table_name, COUNT(*) AS row_count FROM weather_condition
UNION ALL
SELECT 'traffic_level' AS table_name, COUNT(*) AS row_count FROM traffic_level
UNION ALL
SELECT 'order_type' AS table_name, COUNT(*) AS row_count FROM order_type
UNION ALL
SELECT 'rider' AS table_name, COUNT(*) AS row_count FROM rider
UNION ALL
SELECT 'delivery_order' AS table_name, COUNT(*) AS row_count FROM delivery_order
UNION ALL
SELECT 'order_assignment' AS table_name, COUNT(*) AS row_count FROM order_assignment
UNION ALL
SELECT 'audit_log' AS table_name, COUNT(*) AS row_count FROM audit_log;
