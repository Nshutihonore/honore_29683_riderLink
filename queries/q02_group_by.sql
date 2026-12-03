-- =====================================================================
-- File      : q02_group_by.sql
-- Purpose   : Test queries with GROUP BY, HAVING and aggregates.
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

PROMPT === 1. Orders and average delivery minutes per traffic level ===
SELECT t.level_name AS traffic, COUNT(*) AS orders, ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes
FROM delivery_order o
JOIN traffic_level t ON t.traffic_id = o.traffic_id
JOIN order_assignment oa ON oa.order_id = o.order_id
GROUP BY t.level_name ORDER BY avg_minutes DESC;

PROMPT === 2. Deliveries per vehicle type ===
SELECT vt.type_name, vt.max_active_orders, COUNT(*) AS deliveries, ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes
FROM order_assignment oa JOIN vehicle_type vt ON vt.vehicle_type_id = oa.vehicle_type_id
GROUP BY vt.type_name, vt.max_active_orders ORDER BY deliveries DESC;

PROMPT === 3. HAVING: cities with more than 200 deliveries ===
SELECT sc.city_name, COUNT(*) AS deliveries
FROM order_assignment oa JOIN rider rd ON rd.rider_id = oa.rider_id JOIN service_city sc ON sc.city_code = rd.city_code
GROUP BY sc.city_name HAVING COUNT(*) > 200 ORDER BY deliveries DESC;

PROMPT === 4. Orders per hour of day (uses the function-based index expression) ===
SELECT TO_CHAR(time_ordered, 'HH24') AS hour_of_day, COUNT(*) AS orders
FROM delivery_order WHERE time_ordered IS NOT NULL GROUP BY TO_CHAR(time_ordered, 'HH24') ORDER BY 1;
