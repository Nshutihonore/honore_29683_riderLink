-- =====================================================================
-- File      : q04_views.sql
-- Purpose   : Queries every view and shows the result.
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

PROMPT === vw_order_details (reporting view) ===
SELECT * FROM vw_order_details ORDER BY order_id FETCH FIRST 10 ROWS ONLY;
PROMPT === vw_daily_summary (GROUP BY day) ===
SELECT * FROM vw_daily_summary ORDER BY order_date FETCH FIRST 10 ROWS ONLY;
PROMPT === vw_city_workload (GROUP BY city) ===
SELECT * FROM vw_city_workload ORDER BY deliveries DESC;
PROMPT === vw_rider_performance (WITH READ ONLY) ===
SELECT * FROM vw_rider_performance ORDER BY deliveries DESC FETCH FIRST 10 ROWS ONLY;
PROMPT === vw_delivered_orders (WITH CHECK OPTION) ===
SELECT COUNT(*) AS delivered_orders FROM vw_delivered_orders;
SELECT * FROM vw_delivered_orders ORDER BY order_id FETCH FIRST 5 ROWS ONLY;
