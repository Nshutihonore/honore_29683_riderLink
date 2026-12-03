-- =====================================================================
-- File      : q05_index_plan.sql
-- Purpose   : Shows the execution plan of one query BEFORE and AFTER the foreign key index on DELIVERY_ORDER.RESTAURANT_ID.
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

-- The query: all orders of one restaurant, found through its location. 10.035573, 76.336958 is a restaurant with 9 orders.
-- Run with F5 and screenshot both plans. Look at the line for DELIVERY_ORDER: TABLE ACCESS FULL (before) against INDEX RANGE SCAN (after).

PROMPT === BEFORE: drop the index and refresh statistics ===
DROP INDEX idx_delivery_order_restaurant_id;
BEGIN DBMS_STATS.GATHER_TABLE_STATS(USER, 'DELIVERY_ORDER', cascade => TRUE); END;
/
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
SELECT o.order_id, o.order_date, o.status
FROM delivery_order o JOIN restaurant r ON r.restaurant_id = o.restaurant_id
WHERE r.latitude = 10.035573 AND r.longitude = 76.336958;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'before', 'BASIC +COST +ROWS'));

PROMPT === AFTER: create the index again in the index tablespace ===
CREATE INDEX idx_delivery_order_restaurant_id ON delivery_order (restaurant_id) TABLESPACE riderlink_idx;
BEGIN DBMS_STATS.GATHER_TABLE_STATS(USER, 'DELIVERY_ORDER', cascade => TRUE); END;
/
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
SELECT o.order_id, o.order_date, o.status
FROM delivery_order o JOIN restaurant r ON r.restaurant_id = o.restaurant_id
WHERE r.latitude = 10.035573 AND r.longitude = 76.336958;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'after', 'BASIC +COST +ROWS'));

-- If the AFTER plan still shows TABLE ACCESS FULL (a very small table can make the optimizer prefer a full scan),
-- repeat the AFTER step with this hint and screenshot that plan too:
--   SELECT /*+ INDEX(o idx_delivery_order_restaurant_id) */ o.order_id, o.order_date, o.status ... (same query)
