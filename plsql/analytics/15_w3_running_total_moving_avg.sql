-- =====================================================================
-- File      : 15_w3_running_total_moving_avg.sql
-- Purpose   : Window functions SUM OVER and AVG OVER with a frame: running total of orders and a 7-day moving average of delivery time. Business question: is delivery time getting better or worse over time?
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

-- Business question: How many orders have we handled so far, and is the typical delivery time trending up or down?
-- Decision it supports: whether service is slowing down as volume grows (then add riders), or staying steady.
WITH daily AS (
  SELECT o.order_date,
         COUNT(*)                         AS orders,
         ROUND(AVG(oa.time_taken_min), 1) AS avg_minutes
    FROM delivery_order o
    LEFT JOIN order_assignment oa ON oa.order_id = o.order_id
   GROUP BY o.order_date
)
SELECT order_date, orders,
       SUM(orders) OVER (ORDER BY order_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_orders,
       avg_minutes,
       ROUND(AVG(avg_minutes) OVER (ORDER BY order_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS moving_avg_7day_minutes
  FROM daily
 ORDER BY order_date;
