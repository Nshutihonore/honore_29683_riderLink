-- =====================================================================
-- File      : q01_joins.sql
-- Purpose   : Test queries with joins (INNER, LEFT, multi-table).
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

PROMPT === 1. INNER JOIN: each order with its restaurant, type and rider (first 10) ===
SELECT o.order_id, ot.type_name AS order_type, rd.rider_code, oa.time_taken_min
FROM delivery_order o
JOIN order_type ot       ON ot.order_type_id = o.order_type_id
JOIN order_assignment oa ON oa.order_id = o.order_id
JOIN rider rd            ON rd.rider_id = oa.rider_id
ORDER BY o.order_id FETCH FIRST 10 ROWS ONLY;

PROMPT === 2. LEFT JOIN: orders whose weather is unknown (weather_id is NULL) ===
SELECT o.order_id, o.order_date, w.weather_name
FROM delivery_order o LEFT JOIN weather_condition w ON w.weather_id = o.weather_id
WHERE w.weather_id IS NULL ORDER BY o.order_id FETCH FIRST 10 ROWS ONLY;

PROMPT === 3. LEFT JOIN: riders with no deliveries (expected: none) ===
SELECT rd.rider_code FROM rider rd LEFT JOIN order_assignment oa ON oa.rider_id = rd.rider_id WHERE oa.assignment_id IS NULL;

PROMPT === 4. Multi-table join: city, vehicle and traffic for jam orders ===
SELECT sc.city_name, vt.type_name AS vehicle, t.level_name AS traffic, COUNT(*) AS orders
FROM order_assignment oa
JOIN delivery_order o  ON o.order_id = oa.order_id
JOIN traffic_level t   ON t.traffic_id = o.traffic_id
JOIN rider rd          ON rd.rider_id = oa.rider_id
JOIN service_city sc   ON sc.city_code = rd.city_code
JOIN vehicle_type vt   ON vt.vehicle_type_id = oa.vehicle_type_id
WHERE t.level_name = 'Jam'
GROUP BY sc.city_name, vt.type_name, t.level_name ORDER BY orders DESC FETCH FIRST 10 ROWS ONLY;
