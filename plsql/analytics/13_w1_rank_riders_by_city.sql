-- =====================================================================
-- File      : 13_w1_rank_riders_by_city.sql
-- Purpose   : Window functions RANK, DENSE_RANK and AVG OVER: the fastest riders in each city. Business question: which riders deliver fastest compared with the other riders of their own city?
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

-- Business question: In each city, which riders are the fastest, and how far from the city average are they?
-- Decision it supports: who gets the busy shifts or a bonus, and who needs coaching.
-- Only riders with enough deliveries are ranked (setting MIN_ORDERS_FOR_RANKING), so one lucky delivery cannot win.
WITH rider_stats AS (
  SELECT r.rider_code, r.city_code,
         COUNT(*)                         AS deliveries,
         ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes
    FROM rider r
    JOIN order_assignment oa ON oa.rider_id = r.rider_id
   WHERE oa.time_taken_min IS NOT NULL
   GROUP BY r.rider_code, r.city_code
  HAVING COUNT(*) >= TO_NUMBER(fn_get_config('MIN_ORDERS_FOR_RANKING'))
),
ranked AS (
  SELECT city_code, rider_code, deliveries, avg_minutes,
         RANK()       OVER (PARTITION BY city_code ORDER BY avg_minutes) AS rank_in_city,
         DENSE_RANK() OVER (ORDER BY avg_minutes)                        AS rank_overall,
         ROUND(avg_minutes - AVG(avg_minutes) OVER (PARTITION BY city_code), 1) AS diff_vs_city_avg
    FROM rider_stats
)
SELECT city_code, rank_in_city, rider_code, deliveries, avg_minutes, diff_vs_city_avg, rank_overall
  FROM ranked
 WHERE rank_in_city <= 3
 ORDER BY city_code, rank_in_city, rider_code;
