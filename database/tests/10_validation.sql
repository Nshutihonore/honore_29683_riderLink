-- =====================================================================
-- File      : 10_validation.sql
-- Purpose   : Validates the load: row counts against staging, no orphan child rows, constraints ENABLED and VALIDATED, and the cleaning log.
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

PROMPT === 1. Row counts: staging against the tables ===
SELECT 'orders: STG_CLEAN rows vs DELIVERY_ORDER' AS check_name, (SELECT COUNT(*) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM delivery_order) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean) = (SELECT COUNT(*) FROM delivery_order) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'assignments: STG_CLEAN rows vs ORDER_ASSIGNMENT' AS check_name, (SELECT COUNT(*) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM order_assignment) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean) = (SELECT COUNT(*) FROM order_assignment) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'raw staging rows vs STG_CLEAN (duplicates removed)' AS check_name, (SELECT COUNT(*) FROM stg_food_delivery) AS expected, (SELECT COUNT(*) FROM stg_clean) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_food_delivery) = (SELECT COUNT(*) FROM stg_clean) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'restaurants: distinct locations vs RESTAURANT' AS check_name, (SELECT COUNT(*) FROM (SELECT DISTINCT rest_lat_n, rest_lon_n FROM stg_clean)) AS expected, (SELECT COUNT(*) FROM restaurant) AS actual, CASE WHEN (SELECT COUNT(*) FROM (SELECT DISTINCT rest_lat_n, rest_lon_n FROM stg_clean)) = (SELECT COUNT(*) FROM restaurant) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'riders: distinct rider codes vs RIDER' AS check_name, (SELECT COUNT(DISTINCT delivery_person_id) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM rider) AS actual, CASE WHEN (SELECT COUNT(DISTINCT delivery_person_id) FROM stg_clean) = (SELECT COUNT(*) FROM rider) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'cities: distinct city codes vs SERVICE_CITY' AS check_name, (SELECT COUNT(DISTINCT city_code) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM service_city) AS actual, CASE WHEN (SELECT COUNT(DISTINCT city_code) FROM stg_clean) = (SELECT COUNT(*) FROM service_city) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'area types: distinct values vs AREA_TYPE' AS check_name, (SELECT COUNT(DISTINCT city) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM area_type) AS actual, CASE WHEN (SELECT COUNT(DISTINCT city) FROM stg_clean) = (SELECT COUNT(*) FROM area_type) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'weather: distinct values vs WEATHER_CONDITION' AS check_name, (SELECT COUNT(DISTINCT weatherconditions) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM weather_condition) AS actual, CASE WHEN (SELECT COUNT(DISTINCT weatherconditions) FROM stg_clean) = (SELECT COUNT(*) FROM weather_condition) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'traffic: distinct values vs TRAFFIC_LEVEL' AS check_name, (SELECT COUNT(DISTINCT road_traffic_density) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM traffic_level) AS actual, CASE WHEN (SELECT COUNT(DISTINCT road_traffic_density) FROM stg_clean) = (SELECT COUNT(*) FROM traffic_level) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'order types: distinct values vs ORDER_TYPE' AS check_name, (SELECT COUNT(DISTINCT type_of_order) FROM stg_clean) AS expected, (SELECT COUNT(*) FROM order_type) AS actual, CASE WHEN (SELECT COUNT(DISTINCT type_of_order) FROM stg_clean) = (SELECT COUNT(*) FROM order_type) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'missing weather (NaN) kept as NULL' AS check_name, (SELECT COUNT(*) FROM stg_clean WHERE weatherconditions IS NULL) AS expected, (SELECT COUNT(*) FROM delivery_order WHERE weather_id IS NULL) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean WHERE weatherconditions IS NULL) = (SELECT COUNT(*) FROM delivery_order WHERE weather_id IS NULL) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'missing traffic (NaN) kept as NULL' AS check_name, (SELECT COUNT(*) FROM stg_clean WHERE road_traffic_density IS NULL) AS expected, (SELECT COUNT(*) FROM delivery_order WHERE traffic_id IS NULL) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean WHERE road_traffic_density IS NULL) = (SELECT COUNT(*) FROM delivery_order WHERE traffic_id IS NULL) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'missing area (NaN) kept as NULL' AS check_name, (SELECT COUNT(*) FROM stg_clean WHERE city IS NULL) AS expected, (SELECT COUNT(*) FROM delivery_order WHERE area_type_id IS NULL) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean WHERE city IS NULL) = (SELECT COUNT(*) FROM delivery_order WHERE area_type_id IS NULL) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual
UNION ALL
SELECT 'missing order time (NaN) kept as NULL' AS check_name, (SELECT COUNT(*) FROM stg_clean WHERE time_orderd IS NULL) AS expected, (SELECT COUNT(*) FROM delivery_order WHERE time_ordered IS NULL) AS actual, CASE WHEN (SELECT COUNT(*) FROM stg_clean WHERE time_orderd IS NULL) = (SELECT COUNT(*) FROM delivery_order WHERE time_ordered IS NULL) THEN 'OK' ELSE 'DIFFERENT' END AS result FROM dual;

-- Why the counts differ where they differ:
--  * STG_CLEAN = staging when there are no duplicate IDs (the data has none; step 5 of the cleaning log shows 0).
--  * DELIVERY_ORDER and ORDER_ASSIGNMENT = STG_CLEAN: every raw row became exactly one order and one assignment.
--  * RESTAURANT, RIDER, SERVICE_CITY and the lookup tables are SMALLER than STG_CLEAN because one restaurant, rider, city or value
--    appears in many orders and is stored once (normalization). The query above compares them with the DISTINCT count instead.

PROMPT === 2. Rows in every table ===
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

PROMPT === 3. Orphans: child rows whose parent is missing (every value must be 0) ===
SELECT 'rider.city_code' AS foreign_key, COUNT(*) AS orphan_rows FROM rider c WHERE c.city_code IS NOT NULL AND NOT EXISTS (SELECT 1 FROM service_city p WHERE p.city_code = c.city_code)
UNION ALL
SELECT 'delivery_order.restaurant_id' AS foreign_key, COUNT(*) AS orphan_rows FROM delivery_order c WHERE c.restaurant_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM restaurant p WHERE p.restaurant_id = c.restaurant_id)
UNION ALL
SELECT 'delivery_order.order_type_id' AS foreign_key, COUNT(*) AS orphan_rows FROM delivery_order c WHERE c.order_type_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM order_type p WHERE p.order_type_id = c.order_type_id)
UNION ALL
SELECT 'delivery_order.area_type_id' AS foreign_key, COUNT(*) AS orphan_rows FROM delivery_order c WHERE c.area_type_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM area_type p WHERE p.area_type_id = c.area_type_id)
UNION ALL
SELECT 'delivery_order.weather_id' AS foreign_key, COUNT(*) AS orphan_rows FROM delivery_order c WHERE c.weather_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM weather_condition p WHERE p.weather_id = c.weather_id)
UNION ALL
SELECT 'delivery_order.traffic_id' AS foreign_key, COUNT(*) AS orphan_rows FROM delivery_order c WHERE c.traffic_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM traffic_level p WHERE p.traffic_id = c.traffic_id)
UNION ALL
SELECT 'order_assignment.order_id' AS foreign_key, COUNT(*) AS orphan_rows FROM order_assignment c WHERE c.order_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM delivery_order p WHERE p.order_id = c.order_id)
UNION ALL
SELECT 'order_assignment.rider_id' AS foreign_key, COUNT(*) AS orphan_rows FROM order_assignment c WHERE c.rider_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM rider p WHERE p.rider_id = c.rider_id)
UNION ALL
SELECT 'order_assignment.vehicle_type_id' AS foreign_key, COUNT(*) AS orphan_rows FROM order_assignment c WHERE c.vehicle_type_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vehicle_type p WHERE p.vehicle_type_id = c.vehicle_type_id)
UNION ALL
SELECT 'audit_log.order_id' AS foreign_key, COUNT(*) AS orphan_rows FROM audit_log c WHERE c.order_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM delivery_order p WHERE p.order_id = c.order_id)
UNION ALL
SELECT 'audit_log.rider_id' AS foreign_key, COUNT(*) AS orphan_rows FROM audit_log c WHERE c.rider_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM rider p WHERE p.rider_id = c.rider_id);

PROMPT === 4. Constraints: all must be ENABLED and VALIDATED ===
SELECT constraint_type AS type, status, validated, COUNT(*) AS how_many
FROM user_constraints WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG')
GROUP BY constraint_type, status, validated ORDER BY constraint_type;
SELECT COUNT(*) AS not_enabled_or_not_validated FROM user_constraints
WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG') AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

PROMPT === 5. Cleaning log: rows changed by each step ===
SELECT step_no, step_desc, rows_changed FROM clean_log ORDER BY step_no;

PROMPT === 6. Main tables hold more than 100 rows ===
SELECT (SELECT COUNT(*) FROM delivery_order) AS delivery_order, (SELECT COUNT(*) FROM order_assignment) AS order_assignment,
       (SELECT COUNT(*) FROM rider) AS rider, (SELECT COUNT(*) FROM restaurant) AS restaurant FROM dual;
