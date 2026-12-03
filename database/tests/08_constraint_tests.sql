-- =====================================================================
-- File      : 08_constraint_tests.sql
-- Purpose   : Proves each constraint type works: one insert or update that Oracle correctly rejects, with the error message. Nothing is saved (ROLLBACK at the end).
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

-- Each statement below is MEANT to fail. Read the ORA- error in the Script Output: that is the evidence.
-- Do not worry that the script shows errors; run it with F5 and screenshot the output.

PROMPT === 1. PRIMARY KEY: insert a city code that already exists ===
INSERT INTO service_city (city_code, city_name) VALUES ('INDO', 'Indore again');

PROMPT === 2. UNIQUE: insert a second rider with an existing rider_code ===
INSERT INTO rider (rider_code, city_code) SELECT rider_code, city_code FROM rider WHERE ROWNUM = 1;

PROMPT === 2b. UNIQUE (composite): the same restaurant location twice ===
INSERT INTO restaurant (latitude, longitude) SELECT latitude, longitude FROM restaurant WHERE ROWNUM = 1;

PROMPT === 3. FOREIGN KEY: a rider whose city does not exist ===
INSERT INTO rider (rider_code, city_code) VALUES ('ZZZRES01DEL01', 'ZZZ');

PROMPT === 4. NOT NULL: a restaurant without latitude ===
INSERT INTO restaurant (latitude, longitude) VALUES (NULL, 30.05);

PROMPT === 5. CHECK (insert): a vehicle type that is not allowed ===
INSERT INTO vehicle_type (type_name, max_active_orders) VALUES ('drone', 3);

PROMPT === 5b. CHECK (update): a rating of 9 (scale is 1 to 5) ===
UPDATE order_assignment SET rider_rating = 9 WHERE ROWNUM = 1;

PROMPT === 5c. CHECK (update): an order status that does not exist ===
UPDATE delivery_order SET status = 'LOST' WHERE ROWNUM = 1;

PROMPT === 5d. CHECK (project rule): an order time on a different day than the order date ===
UPDATE delivery_order SET time_ordered = order_date + 3 + 10/24 WHERE time_ordered IS NOT NULL AND ROWNUM = 1;

PROMPT === 6. DEFAULT: insert an order without status and is_festival; Oracle fills 'NEW' and 'N' ===
INSERT INTO delivery_order (order_id, restaurant_id, order_type_id, order_date, dest_latitude, dest_longitude)
VALUES ('0xfffe', (SELECT MIN(restaurant_id) FROM restaurant), (SELECT MIN(order_type_id) FROM order_type), DATE '2022-04-01', 22.7, 75.8);
SELECT order_id, status, is_festival FROM delivery_order WHERE order_id = '0xfffe';

PROMPT === 7. VIEW WITH CHECK OPTION: insert a NEW order through the delivered-orders view ===
INSERT INTO vw_delivered_orders (order_id, restaurant_id, order_type_id, order_date, dest_latitude, dest_longitude, status)
VALUES ('0xfffd', (SELECT MIN(restaurant_id) FROM restaurant), (SELECT MIN(order_type_id) FROM order_type), DATE '2022-04-01', 22.7, 75.8, 'NEW');

PROMPT === 8. VIEW WITH READ ONLY: delete through the rider performance view ===
DELETE FROM vw_rider_performance WHERE ROWNUM = 1;

ROLLBACK;

PROMPT === 9. Status of all constraints (summary, then the full list) ===
SELECT constraint_type AS type, status, validated, COUNT(*) AS how_many
FROM user_constraints WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG')
GROUP BY constraint_type, status, validated ORDER BY constraint_type;

SELECT table_name, constraint_name,
       DECODE(constraint_type, 'P','PRIMARY KEY', 'U','UNIQUE', 'R','FOREIGN KEY', 'C','CHECK / NOT NULL') AS type,
       status, validated, delete_rule
FROM user_constraints WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG')
ORDER BY table_name, DECODE(constraint_type,'P',1,'U',2,'R',3,'C',4), constraint_name;

PROMPT === 10. Constraints with a system-generated name (expected: 0) ===
SELECT COUNT(*) AS system_named FROM user_constraints
WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG') AND constraint_name LIKE 'SYS\_C%' ESCAPE '\';
