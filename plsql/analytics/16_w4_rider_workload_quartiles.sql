-- =====================================================================
-- File      : 16_w4_rider_workload_quartiles.sql
-- Purpose   : Window functions NTILE, RATIO_TO_REPORT and ROW_NUMBER: riders grouped into workload quartiles with their share of all deliveries and their late-delivery rate. Business question: is work spread fairly, and do the busiest riders deliver late more often?
-- Student   : NAYIHIKI Nshuti Honore
-- Student ID: 29683
-- Group     : Wednesday (wed)
-- Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
-- Course    : INSY 8311 Database Development with PL/SQL (AUCA)
-- PDB       : wed_29683_honore_riderlink_db
-- Run as    : honore_admin, connected to the PDB wed_29683_honore_riderlink_db (SQL Developer, F5 Run Script)
-- =====================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
SET DEFINE OFF

-- Business question: Is the work spread fairly between riders, and are the busiest riders the ones who are late?
-- Decision it supports: move orders away from the top-quartile riders and check whether heavy load causes late deliveries.
-- 'Late' means more minutes than the setting LATE_THRESHOLD_MIN.
WITH rider_load AS (
  SELECT r.rider_code, r.city_code,
         COUNT(*) AS deliveries,
         SUM(CASE WHEN oa.time_taken_min > TO_NUMBER(fn_get_config('LATE_THRESHOLD_MIN')) THEN 1 ELSE 0 END) AS late_deliveries
    FROM rider r
    JOIN order_assignment oa ON oa.rider_id = r.rider_id
   WHERE oa.time_taken_min IS NOT NULL
   GROUP BY r.rider_code, r.city_code
),
banded AS (
  SELECT NTILE(4) OVER (ORDER BY deliveries DESC)                 AS load_quartile,   -- 1 = busiest quarter
         ROW_NUMBER() OVER (ORDER BY deliveries DESC, rider_code) AS busy_rank,
         rider_code, city_code, deliveries,
         ROUND(100 * RATIO_TO_REPORT(deliveries) OVER (), 2)      AS share_of_all_pct,
         ROUND(100 * late_deliveries / deliveries, 1)             AS late_pct
    FROM rider_load
)
SELECT load_quartile, busy_rank, rider_code, city_code, deliveries, share_of_all_pct, late_pct,
       ROUND(AVG(late_pct) OVER (PARTITION BY load_quartile), 1) AS quartile_avg_late_pct
  FROM banded
 ORDER BY busy_rank;
