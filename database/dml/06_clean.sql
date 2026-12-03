-- =====================================================================
-- File      : 06_clean.sql
-- Purpose   : Cleans a COPY of the staging table (STG_CLEAN) step by step and records in CLEAN_LOG how many rows each step changed. The raw staging table is never changed.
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

-- Work on a copy so STG_FOOD_DELIVERY keeps the raw data exactly as loaded.
CREATE TABLE stg_clean TABLESPACE riderlink_data AS SELECT * FROM stg_food_delivery;

-- Typed columns that receive the converted values (text -> DATE / NUMBER).
ALTER TABLE stg_clean ADD (
  is_festival       CHAR(1),
  city_code         VARCHAR2(10),
  order_date_d      DATE,
  time_ordered_dt   DATE,
  picked_up_dt      DATE,
  age_n             NUMBER(3),
  rating_n          NUMBER(3,1),
  rest_lat_n        NUMBER(9,6),
  rest_lon_n        NUMBER(9,6),
  dest_lat_n        NUMBER(9,6),
  dest_lon_n        NUMBER(9,6),
  vehicle_condition_n NUMBER(1),
  other_deliveries_n  NUMBER(1),
  time_taken_n      NUMBER(3));

CREATE TABLE clean_log (
  step_no       NUMBER(3)      CONSTRAINT nn_clean_log_step_no NOT NULL,
  step_desc     VARCHAR2(200)  CONSTRAINT nn_clean_log_step_desc NOT NULL,
  rows_changed  NUMBER(10)     CONSTRAINT nn_clean_log_rows_changed NOT NULL,
  logged_at     DATE           DEFAULT SYSDATE
) TABLESPACE riderlink_data;
INSERT INTO clean_log (step_no, step_desc, rows_changed) SELECT 0, 'Rows loaded in staging (before cleaning)', COUNT(*) FROM stg_clean;
COMMIT;

-- Step 1: Trim leading/trailing spaces and carriage returns in all 20 text columns
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET
    id = TRIM(REPLACE(id, CHR(13), '')),
    delivery_person_id = TRIM(REPLACE(delivery_person_id, CHR(13), '')),
    delivery_person_age = TRIM(REPLACE(delivery_person_age, CHR(13), '')),
    delivery_person_ratings = TRIM(REPLACE(delivery_person_ratings, CHR(13), '')),
    restaurant_latitude = TRIM(REPLACE(restaurant_latitude, CHR(13), '')),
    restaurant_longitude = TRIM(REPLACE(restaurant_longitude, CHR(13), '')),
    delivery_location_latitude = TRIM(REPLACE(delivery_location_latitude, CHR(13), '')),
    delivery_location_longitude = TRIM(REPLACE(delivery_location_longitude, CHR(13), '')),
    order_date = TRIM(REPLACE(order_date, CHR(13), '')),
    time_orderd = TRIM(REPLACE(time_orderd, CHR(13), '')),
    time_order_picked = TRIM(REPLACE(time_order_picked, CHR(13), '')),
    weatherconditions = TRIM(REPLACE(weatherconditions, CHR(13), '')),
    road_traffic_density = TRIM(REPLACE(road_traffic_density, CHR(13), '')),
    vehicle_condition = TRIM(REPLACE(vehicle_condition, CHR(13), '')),
    type_of_order = TRIM(REPLACE(type_of_order, CHR(13), '')),
    type_of_vehicle = TRIM(REPLACE(type_of_vehicle, CHR(13), '')),
    multiple_deliveries = TRIM(REPLACE(multiple_deliveries, CHR(13), '')),
    festival = TRIM(REPLACE(festival, CHR(13), '')),
    city = TRIM(REPLACE(city, CHR(13), '')),
    time_taken_min = TRIM(REPLACE(time_taken_min, CHR(13), ''))
  WHERE id <> TRIM(REPLACE(id, CHR(13), ''))
     OR delivery_person_id <> TRIM(REPLACE(delivery_person_id, CHR(13), ''))
     OR delivery_person_age <> TRIM(REPLACE(delivery_person_age, CHR(13), ''))
     OR delivery_person_ratings <> TRIM(REPLACE(delivery_person_ratings, CHR(13), ''))
     OR restaurant_latitude <> TRIM(REPLACE(restaurant_latitude, CHR(13), ''))
     OR restaurant_longitude <> TRIM(REPLACE(restaurant_longitude, CHR(13), ''))
     OR delivery_location_latitude <> TRIM(REPLACE(delivery_location_latitude, CHR(13), ''))
     OR delivery_location_longitude <> TRIM(REPLACE(delivery_location_longitude, CHR(13), ''))
     OR order_date <> TRIM(REPLACE(order_date, CHR(13), ''))
     OR time_orderd <> TRIM(REPLACE(time_orderd, CHR(13), ''))
     OR time_order_picked <> TRIM(REPLACE(time_order_picked, CHR(13), ''))
     OR weatherconditions <> TRIM(REPLACE(weatherconditions, CHR(13), ''))
     OR road_traffic_density <> TRIM(REPLACE(road_traffic_density, CHR(13), ''))
     OR vehicle_condition <> TRIM(REPLACE(vehicle_condition, CHR(13), ''))
     OR type_of_order <> TRIM(REPLACE(type_of_order, CHR(13), ''))
     OR type_of_vehicle <> TRIM(REPLACE(type_of_vehicle, CHR(13), ''))
     OR multiple_deliveries <> TRIM(REPLACE(multiple_deliveries, CHR(13), ''))
     OR festival <> TRIM(REPLACE(festival, CHR(13), ''))
     OR city <> TRIM(REPLACE(city, CHR(13), ''))
     OR time_taken_min <> TRIM(REPLACE(time_taken_min, CHR(13), ''));
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (1, 'Trim leading/trailing spaces and carriage returns in all 20 text columns', v_rows);
  COMMIT;
END;
/

-- Step 2: Remove the label prefixes 'conditions ' (weather) and '(min) ' (time taken)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET weatherconditions = REPLACE(weatherconditions, 'conditions ', ''),
                       time_taken_min    = REPLACE(time_taken_min, '(min) ', '')
  WHERE weatherconditions LIKE 'conditions %' OR time_taken_min LIKE '(min) %';
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (2, 'Remove the label prefixes ''conditions '' (weather) and ''(min) '' (time taken)', v_rows);
  COMMIT;
END;
/

-- Step 3: Turn the text NaN into a real NULL in every column
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET
    id = NULLIF(id, 'NaN'),
    delivery_person_id = NULLIF(delivery_person_id, 'NaN'),
    delivery_person_age = NULLIF(delivery_person_age, 'NaN'),
    delivery_person_ratings = NULLIF(delivery_person_ratings, 'NaN'),
    restaurant_latitude = NULLIF(restaurant_latitude, 'NaN'),
    restaurant_longitude = NULLIF(restaurant_longitude, 'NaN'),
    delivery_location_latitude = NULLIF(delivery_location_latitude, 'NaN'),
    delivery_location_longitude = NULLIF(delivery_location_longitude, 'NaN'),
    order_date = NULLIF(order_date, 'NaN'),
    time_orderd = NULLIF(time_orderd, 'NaN'),
    time_order_picked = NULLIF(time_order_picked, 'NaN'),
    weatherconditions = NULLIF(weatherconditions, 'NaN'),
    road_traffic_density = NULLIF(road_traffic_density, 'NaN'),
    vehicle_condition = NULLIF(vehicle_condition, 'NaN'),
    type_of_order = NULLIF(type_of_order, 'NaN'),
    type_of_vehicle = NULLIF(type_of_vehicle, 'NaN'),
    multiple_deliveries = NULLIF(multiple_deliveries, 'NaN'),
    festival = NULLIF(festival, 'NaN'),
    city = NULLIF(city, 'NaN'),
    time_taken_min = NULLIF(time_taken_min, 'NaN')
  WHERE 'NaN' IN (id, delivery_person_id, delivery_person_age, delivery_person_ratings, restaurant_latitude, restaurant_longitude, delivery_location_latitude, delivery_location_longitude, order_date, time_orderd, time_order_picked, weatherconditions, road_traffic_density, vehicle_condition, type_of_order, type_of_vehicle, multiple_deliveries, festival, city, time_taken_min);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (3, 'Turn the text NaN into a real NULL in every column', v_rows);
  COMMIT;
END;
/

-- Step 4: Merge spelling variant Metropolitian into Metropolitan (area type)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET city = 'Metropolitan' WHERE city = 'Metropolitian';
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (4, 'Merge spelling variant Metropolitian into Metropolitan (area type)', v_rows);
  COMMIT;
END;
/

-- Step 5: Remove duplicate orders (same ID), keeping one row
DECLARE v_rows NUMBER;
BEGIN
  DELETE FROM stg_clean WHERE ROWID IN (
    SELECT rid FROM (SELECT ROWID AS rid, ROW_NUMBER() OVER (PARTITION BY id ORDER BY ROWID) AS rn FROM stg_clean) WHERE rn > 1);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (5, 'Remove duplicate orders (same ID), keeping one row', v_rows);
  COMMIT;
END;
/

-- Step 6: Convert Festival text (Yes/No) to Y/N
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET is_festival = CASE festival WHEN 'Yes' THEN 'Y' WHEN 'No' THEN 'N' END WHERE festival IS NOT NULL;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (6, 'Convert Festival text (Yes/No) to Y/N', v_rows);
  COMMIT;
END;
/

-- Step 7: Derive city_code from the rider code (text before RES)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET city_code = REGEXP_SUBSTR(delivery_person_id, '^(.*)RES[0-9]+DEL[0-9]+$', 1, 1, NULL, 1);
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (7, 'Derive city_code from the rider code (text before RES)', v_rows);
  COMMIT;
END;
/

-- Step 8: Convert dates and times from text to DATE (order date, time ordered, pickup time)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET
    order_date_d    = TO_DATE(order_date, 'DD-MM-YYYY'),
    time_ordered_dt = CASE WHEN time_orderd IS NOT NULL THEN TO_DATE(order_date || ' ' || time_orderd, 'DD-MM-YYYY HH24:MI:SS') END,
    picked_up_dt    = CASE WHEN time_order_picked IS NOT NULL THEN TO_DATE(order_date || ' ' || time_order_picked, 'DD-MM-YYYY HH24:MI:SS') END;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (8, 'Convert dates and times from text to DATE (order date, time ordered, pickup time)', v_rows);
  COMMIT;
END;
/

-- Step 9: Pickup after midnight: move the pickup date to the next day when the pickup time is earlier than the order time
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET picked_up_dt = picked_up_dt + 1
  WHERE time_ordered_dt IS NOT NULL AND picked_up_dt IS NOT NULL AND picked_up_dt < time_ordered_dt;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (9, 'Pickup after midnight: move the pickup date to the next day when the pickup time is earlier than the order time', v_rows);
  COMMIT;
END;
/

-- Step 10: Convert text to numbers (age, rating, coordinates, vehicle condition, other deliveries, minutes taken)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET
    age_n               = TO_NUMBER(delivery_person_age, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    rating_n            = TO_NUMBER(delivery_person_ratings, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    rest_lat_n          = TO_NUMBER(restaurant_latitude, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    rest_lon_n          = TO_NUMBER(restaurant_longitude, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    dest_lat_n          = TO_NUMBER(delivery_location_latitude, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    dest_lon_n          = TO_NUMBER(delivery_location_longitude, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    vehicle_condition_n = TO_NUMBER(vehicle_condition, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    other_deliveries_n  = TO_NUMBER(multiple_deliveries, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
    time_taken_n        = TO_NUMBER(time_taken_min, '999999999.999999', 'NLS_NUMERIC_CHARACTERS=''.,''');
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (10, 'Convert text to numbers (age, rating, coordinates, vehicle condition, other deliveries, minutes taken)', v_rows);
  COMMIT;
END;
/

-- Step 11: Negative coordinates: take the absolute value (all cities are north and east, so the minus sign is an error)
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET rest_lat_n = ABS(rest_lat_n), rest_lon_n = ABS(rest_lon_n), dest_lat_n = ABS(dest_lat_n), dest_lon_n = ABS(dest_lon_n)
  WHERE rest_lat_n < 0 OR rest_lon_n < 0 OR dest_lat_n < 0 OR dest_lon_n < 0;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (11, 'Negative coordinates: take the absolute value (all cities are north and east, so the minus sign is an error)', v_rows);
  COMMIT;
END;
/

-- Step 12: Rider age outside 18 to 70 is impossible: set to NULL
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET age_n = NULL WHERE age_n < 18 OR age_n > 70;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (12, 'Rider age outside 18 to 70 is impossible: set to NULL', v_rows);
  COMMIT;
END;
/

-- Step 13: Rider rating outside 1 to 5 is impossible: set to NULL
DECLARE v_rows NUMBER;
BEGIN
  UPDATE stg_clean SET rating_n = NULL WHERE rating_n < 1 OR rating_n > 5;
  v_rows := SQL%ROWCOUNT;
  INSERT INTO clean_log (step_no, step_desc, rows_changed) VALUES (13, 'Rider rating outside 1 to 5 is impossible: set to NULL', v_rows);
  COMMIT;
END;
/

INSERT INTO clean_log (step_no, step_desc, rows_changed) SELECT 99, 'Rows left in STG_CLEAN after cleaning', COUNT(*) FROM stg_clean;
COMMIT;

-- Result: rows changed by each step.
SELECT step_no, step_desc, rows_changed FROM clean_log ORDER BY step_no;

-- Spot check: a few cleaned rows.
SELECT id, delivery_person_id, city_code, order_date_d, time_ordered_dt, picked_up_dt, age_n, rating_n, rest_lat_n, rest_lon_n, time_taken_n, city, weatherconditions
FROM stg_clean FETCH FIRST 5 ROWS ONLY;
