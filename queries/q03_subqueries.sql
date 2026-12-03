-- =====================================================================
-- File      : q03_subqueries.sql
-- Purpose   : Test queries with subqueries (scalar, IN, EXISTS, correlated).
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

PROMPT === 1. Scalar subquery: deliveries slower than the overall average ===
SELECT COUNT(*) AS slower_than_average, (SELECT ROUND(AVG(time_taken_min), 1) FROM order_assignment) AS overall_average
FROM order_assignment WHERE time_taken_min > (SELECT AVG(time_taken_min) FROM order_assignment);

PROMPT === 2. IN subquery: riders who delivered at least one order in a Jam ===
SELECT rider_code FROM rider WHERE rider_id IN (
  SELECT oa.rider_id FROM order_assignment oa JOIN delivery_order o ON o.order_id = oa.order_id
  JOIN traffic_level t ON t.traffic_id = o.traffic_id WHERE t.level_name = 'Jam')
ORDER BY rider_code FETCH FIRST 10 ROWS ONLY;

PROMPT === 3. EXISTS: restaurants that have at least one festival-day order ===
SELECT r.restaurant_id, r.latitude, r.longitude FROM restaurant r
WHERE EXISTS (SELECT 1 FROM delivery_order o WHERE o.restaurant_id = r.restaurant_id AND o.is_festival = 'Y')
ORDER BY r.restaurant_id FETCH FIRST 10 ROWS ONLY;

PROMPT === 4. Correlated subquery: riders whose average time is above their city average ===
SELECT rp.rider_code, rp.city_code, rp.avg_minutes
FROM vw_rider_performance rp
WHERE rp.avg_minutes > (SELECT AVG(rp2.avg_minutes) FROM vw_rider_performance rp2 WHERE rp2.city_code = rp.city_code)
ORDER BY rp.avg_minutes DESC FETCH FIRST 10 ROWS ONLY;

PROMPT === 5. Subquery in HAVING: restaurants with more orders than the average restaurant ===
SELECT restaurant_id, COUNT(*) AS orders FROM delivery_order GROUP BY restaurant_id
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM delivery_order GROUP BY restaurant_id))
ORDER BY orders DESC;
