-- =====================================================================
-- File      : 14_w2_daily_trend_lag_lead.sql
-- Purpose   : Window functions LAG and LEAD: daily order volume compared with the previous and the next day. Business question: how does demand move from one day to the next?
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

-- Business question: Did demand rise or fall compared with the day before, and what came next?
-- Decision it supports: how many riders to put on shift, and which days need extra riders.
WITH daily AS (
  SELECT order_date, COUNT(*) AS orders
    FROM delivery_order
   GROUP BY order_date
)
SELECT order_date,
       TO_CHAR(order_date, 'DY') AS weekday,
       orders,
       LAG(orders)  OVER (ORDER BY order_date) AS prev_day_orders,
       orders - LAG(orders) OVER (ORDER BY order_date) AS change_vs_prev,
       ROUND(100 * (orders - LAG(orders) OVER (ORDER BY order_date))
             / NULLIF(LAG(orders) OVER (ORDER BY order_date), 0), 1) AS pct_change,
       LEAD(orders) OVER (ORDER BY order_date) AS next_day_orders
  FROM daily
 ORDER BY order_date;
