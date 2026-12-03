-- =====================================================================
-- File      : 04_views.sql
-- Purpose   : Creates five views: reporting (joins), two summaries (GROUP BY), one WITH READ ONLY and one WITH CHECK OPTION.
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

-- 1. REPORTING VIEW: joins eight tables into one readable row per order. Used by dispatchers and by the APEX order list later.
CREATE OR REPLACE VIEW vw_order_details AS
SELECT o.order_id, o.order_date, o.time_ordered, o.status,
       ot.type_name        AS order_type,
       a.area_name, w.weather_name, t.level_name AS traffic_level,
       r.latitude          AS restaurant_latitude,
       r.longitude         AS restaurant_longitude,
       rd.rider_code, sc.city_code, sc.city_name,
       vt.type_name        AS vehicle_type,
       oa.other_deliveries, oa.time_taken_min
FROM delivery_order o
JOIN restaurant r          ON r.restaurant_id  = o.restaurant_id
JOIN order_type ot         ON ot.order_type_id = o.order_type_id
LEFT JOIN area_type a      ON a.area_type_id   = o.area_type_id
LEFT JOIN weather_condition w ON w.weather_id  = o.weather_id
LEFT JOIN traffic_level t  ON t.traffic_id     = o.traffic_id
LEFT JOIN order_assignment oa ON oa.order_id   = o.order_id
LEFT JOIN rider rd         ON rd.rider_id      = oa.rider_id
LEFT JOIN service_city sc  ON sc.city_code     = rd.city_code
LEFT JOIN vehicle_type vt  ON vt.vehicle_type_id = oa.vehicle_type_id;

-- 2. SUMMARY VIEW (GROUP BY day): orders per day with average delivery time. Used for the daily performance report.
CREATE OR REPLACE VIEW vw_daily_summary AS
SELECT o.order_date,
       COUNT(*)                         AS orders,
       ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes,
       MAX(oa.time_taken_min)           AS slowest_minutes,
       SUM(CASE WHEN o.is_festival = 'Y' THEN 1 ELSE 0 END) AS festival_orders
FROM delivery_order o
LEFT JOIN order_assignment oa ON oa.order_id = o.order_id
GROUP BY o.order_date;

-- 3. SUMMARY VIEW (GROUP BY city): riders, orders and speed per city. Used to see where capacity is short.
CREATE OR REPLACE VIEW vw_city_workload AS
SELECT sc.city_code, sc.city_name,
       COUNT(DISTINCT rd.rider_id)       AS riders,
       COUNT(oa.assignment_id)           AS deliveries,
       ROUND(AVG(oa.time_taken_min), 1)  AS avg_minutes
FROM service_city sc
LEFT JOIN rider rd            ON rd.city_code = sc.city_code
LEFT JOIN order_assignment oa ON oa.rider_id  = rd.rider_id
GROUP BY sc.city_code, sc.city_name;

-- 4. PROTECTED VIEW, WITH READ ONLY: rider performance. It is a summary, so nobody should insert or update through it;
--    READ ONLY blocks every INSERT, UPDATE and DELETE on the view.
CREATE OR REPLACE VIEW vw_rider_performance AS
SELECT rd.rider_id, rd.rider_code, rd.city_code,
       COUNT(oa.assignment_id)          AS deliveries,
       ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes,
       ROUND(AVG(oa.rider_rating), 2)   AS avg_rating,
       MAX(oa.other_deliveries)         AS max_parallel_deliveries
FROM rider rd
LEFT JOIN order_assignment oa ON oa.rider_id = rd.rider_id
GROUP BY rd.rider_id, rd.rider_code, rd.city_code
WITH READ ONLY;

-- 5. PROTECTED VIEW, WITH CHECK OPTION: delivered orders. Rows can be changed through it, but only in a way that keeps them
--    visible in the view; an insert or update that sets another status is rejected (ORA-01402).
CREATE OR REPLACE VIEW vw_delivered_orders AS
SELECT order_id, restaurant_id, order_type_id, order_date, time_ordered, dest_latitude, dest_longitude, status
FROM delivery_order
WHERE status = 'DELIVERED'
WITH CHECK OPTION CONSTRAINT ck_vw_delivered_orders_status;

SELECT view_name, read_only FROM user_views WHERE view_name LIKE 'VW\_%' ESCAPE '\' ORDER BY view_name;
