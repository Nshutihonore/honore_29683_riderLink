-- =====================================================================
-- File      : 02_constraints.sql
-- Purpose   : Adds every PRIMARY KEY, UNIQUE, CHECK and FOREIGN KEY constraint with a name from the naming convention. All are created ENABLE VALIDATE.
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

-- Naming convention: pk_<table>, uq_<table>_<column(s)>, ck_<table>_<column>, fk_<child>_<parent>, nn_<table>_<column>.
-- Primary key and unique indexes are stored in the index tablespace (USING INDEX TABLESPACE).

-- ---- PRIMARY KEYS ----
ALTER TABLE service_city ADD CONSTRAINT pk_service_city PRIMARY KEY (city_code)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE vehicle_type ADD CONSTRAINT pk_vehicle_type PRIMARY KEY (vehicle_type_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE restaurant ADD CONSTRAINT pk_restaurant PRIMARY KEY (restaurant_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE area_type ADD CONSTRAINT pk_area_type PRIMARY KEY (area_type_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE weather_condition ADD CONSTRAINT pk_weather_condition PRIMARY KEY (weather_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE traffic_level ADD CONSTRAINT pk_traffic_level PRIMARY KEY (traffic_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE order_type ADD CONSTRAINT pk_order_type PRIMARY KEY (order_type_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE rider ADD CONSTRAINT pk_rider PRIMARY KEY (rider_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE delivery_order ADD CONSTRAINT pk_delivery_order PRIMARY KEY (order_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE order_assignment ADD CONSTRAINT pk_order_assignment PRIMARY KEY (assignment_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (log_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;

-- ---- UNIQUE ----
-- Each vehicle type is stored once.
ALTER TABLE vehicle_type ADD CONSTRAINT uq_vehicle_type_type_name UNIQUE (type_name)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- One physical place is one restaurant; stops the same location being loaded twice.
ALTER TABLE restaurant ADD CONSTRAINT uq_restaurant_latitude_longitude UNIQUE (latitude, longitude)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- Each area name is stored once.
ALTER TABLE area_type ADD CONSTRAINT uq_area_type_area_name UNIQUE (area_name)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- Each weather value is stored once.
ALTER TABLE weather_condition ADD CONSTRAINT uq_weather_condition_weather_name UNIQUE (weather_name)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- Each traffic level is stored once.
ALTER TABLE traffic_level ADD CONSTRAINT uq_traffic_level_level_name UNIQUE (level_name)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- Each order type is stored once.
ALTER TABLE order_type ADD CONSTRAINT uq_order_type_type_name UNIQUE (type_name)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- The rider code from the file identifies one rider; no two riders share it.
ALTER TABLE rider ADD CONSTRAINT uq_rider_rider_code UNIQUE (rider_code)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;
-- The same rider cannot be assigned the same order twice.
ALTER TABLE order_assignment ADD CONSTRAINT uq_order_assignment_order_id_rider_id UNIQUE (order_id, rider_id)
  USING INDEX TABLESPACE riderlink_idx ENABLE VALIDATE;

-- ---- CHECK ----
-- City codes are always stored in capitals.
ALTER TABLE service_city ADD CONSTRAINT ck_service_city_city_code CHECK (city_code = UPPER(city_code)) ENABLE VALIDATE;
-- Only the four known vehicle types.
ALTER TABLE vehicle_type ADD CONSTRAINT ck_vehicle_type_type_name CHECK (type_name IN ('motorcycle','scooter','electric_scooter','bicycle')) ENABLE VALIDATE;
-- A capacity of 0 would make the vehicle useless; above 10 is unsafe.
ALTER TABLE vehicle_type ADD CONSTRAINT ck_vehicle_type_max_active_orders CHECK (max_active_orders BETWEEN 1 AND 10) ENABLE VALIDATE;
-- Valid latitude range.
ALTER TABLE restaurant ADD CONSTRAINT ck_restaurant_latitude CHECK (latitude BETWEEN -90 AND 90) ENABLE VALIDATE;
-- Valid longitude range.
ALTER TABLE restaurant ADD CONSTRAINT ck_restaurant_longitude CHECK (longitude BETWEEN -180 AND 180) ENABLE VALIDATE;
-- Only the three known area types.
ALTER TABLE area_type ADD CONSTRAINT ck_area_type_area_name CHECK (area_name IN ('Metropolitan','Urban','Semi-Urban')) ENABLE VALIDATE;
-- Only the six known weather values.
ALTER TABLE weather_condition ADD CONSTRAINT ck_weather_condition_weather_name CHECK (weather_name IN ('Sunny','Cloudy','Fog','Stormy','Windy','Sandstorms')) ENABLE VALIDATE;
-- Only the four known traffic levels.
ALTER TABLE traffic_level ADD CONSTRAINT ck_traffic_level_level_name CHECK (level_name IN ('Low','Medium','High','Jam')) ENABLE VALIDATE;
-- Only the four known order types.
ALTER TABLE order_type ADD CONSTRAINT ck_order_type_type_name CHECK (type_name IN ('Snack','Meal','Drinks','Buffet')) ENABLE VALIDATE;
-- Rider code must follow the pattern CITY+RES+digits+DEL+digits.
ALTER TABLE rider ADD CONSTRAINT ck_rider_rider_code CHECK (REGEXP_LIKE(rider_code, '^[A-Z]+RES[0-9]+DEL[0-9]+$')) ENABLE VALIDATE;
-- Order code must be 0x followed by hexadecimal digits.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_order_id CHECK (REGEXP_LIKE(order_id, '^0x[0-9a-fA-F]+$')) ENABLE VALIDATE;
-- Valid latitude range.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_dest_latitude CHECK (dest_latitude BETWEEN -90 AND 90) ENABLE VALIDATE;
-- Valid longitude range.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_dest_longitude CHECK (dest_longitude BETWEEN -180 AND 180) ENABLE VALIDATE;
-- Only Y or N.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_is_festival CHECK (is_festival IN ('Y','N')) ENABLE VALIDATE;
-- Only the five known statuses.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_status CHECK (status IN ('NEW','CONFIRMED','REJECTED','ASSIGNED','DELIVERED')) ENABLE VALIDATE;
-- The order time must fall on the order date.
ALTER TABLE delivery_order ADD CONSTRAINT ck_delivery_order_time_ordered CHECK (time_ordered IS NULL OR TRUNC(time_ordered) = order_date) ENABLE VALIDATE;
-- Condition score is 0 to 3.
ALTER TABLE order_assignment ADD CONSTRAINT ck_order_assignment_vehicle_condition CHECK (vehicle_condition BETWEEN 0 AND 3) ENABLE VALIDATE;
-- Riders must be adults; NULL is allowed.
ALTER TABLE order_assignment ADD CONSTRAINT ck_order_assignment_rider_age CHECK (rider_age BETWEEN 18 AND 70) ENABLE VALIDATE;
-- Rating scale is 1 to 5; NULL is allowed.
ALTER TABLE order_assignment ADD CONSTRAINT ck_order_assignment_rider_rating CHECK (rider_rating BETWEEN 1 AND 5) ENABLE VALIDATE;
-- The data has 0 to 3 other deliveries at the same time.
ALTER TABLE order_assignment ADD CONSTRAINT ck_order_assignment_other_deliveries CHECK (other_deliveries BETWEEN 0 AND 3) ENABLE VALIDATE;
-- A delivery cannot take zero or negative minutes.
ALTER TABLE order_assignment ADD CONSTRAINT ck_order_assignment_time_taken_min CHECK (time_taken_min > 0) ENABLE VALIDATE;
-- Only two possible outcomes.
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_outcome CHECK (outcome IN ('ALLOWED','DENIED')) ENABLE VALIDATE;

-- ---- FOREIGN KEYS (rule chosen for each; the reasons are in data_dictionary.md) ----
-- NO ACTION: A city that still has riders must not be deleted; the riders would be left without a city.
ALTER TABLE rider ADD CONSTRAINT fk_rider_service_city FOREIGN KEY (city_code)
  REFERENCES service_city (city_code) ENABLE VALIDATE;
-- NO ACTION: Order history must never be lost, so a restaurant with orders cannot be deleted.
ALTER TABLE delivery_order ADD CONSTRAINT fk_delivery_order_restaurant FOREIGN KEY (restaurant_id)
  REFERENCES restaurant (restaurant_id) ENABLE VALIDATE;
-- NO ACTION: An order type that is in use cannot be removed; the order would lose what was ordered.
ALTER TABLE delivery_order ADD CONSTRAINT fk_delivery_order_order_type FOREIGN KEY (order_type_id)
  REFERENCES order_type (order_type_id) ENABLE VALIDATE;
-- SET NULL: The area is only a descriptive detail (already optional). If the lookup row is removed the order stays and the area becomes unknown.
ALTER TABLE delivery_order ADD CONSTRAINT fk_delivery_order_area_type FOREIGN KEY (area_type_id)
  REFERENCES area_type (area_type_id)
  ON DELETE SET NULL ENABLE VALIDATE;
-- SET NULL: Weather is optional context. Removing a weather value keeps the order and marks the weather unknown.
ALTER TABLE delivery_order ADD CONSTRAINT fk_delivery_order_weather_condition FOREIGN KEY (weather_id)
  REFERENCES weather_condition (weather_id)
  ON DELETE SET NULL ENABLE VALIDATE;
-- SET NULL: Traffic is optional context. Removing a level keeps the order and marks the traffic unknown.
ALTER TABLE delivery_order ADD CONSTRAINT fk_delivery_order_traffic_level FOREIGN KEY (traffic_id)
  REFERENCES traffic_level (traffic_id)
  ON DELETE SET NULL ENABLE VALIDATE;
-- CASCADE: An assignment has no meaning without its order, so deleting an order removes its assignments.
ALTER TABLE order_assignment ADD CONSTRAINT fk_order_assignment_delivery_order FOREIGN KEY (order_id)
  REFERENCES delivery_order (order_id)
  ON DELETE CASCADE ENABLE VALIDATE;
-- NO ACTION: A rider with delivery history cannot be deleted; the history of who delivered what must stay.
ALTER TABLE order_assignment ADD CONSTRAINT fk_order_assignment_rider FOREIGN KEY (rider_id)
  REFERENCES rider (rider_id) ENABLE VALIDATE;
-- NO ACTION: A vehicle type in use cannot be deleted; old assignments would lose their vehicle.
ALTER TABLE order_assignment ADD CONSTRAINT fk_order_assignment_vehicle_type FOREIGN KEY (vehicle_type_id)
  REFERENCES vehicle_type (vehicle_type_id) ENABLE VALIDATE;
-- NO ACTION: The audit trail must survive: an order that has log entries cannot be deleted by accident.
ALTER TABLE audit_log ADD CONSTRAINT fk_audit_log_delivery_order FOREIGN KEY (order_id)
  REFERENCES delivery_order (order_id) ENABLE VALIDATE;
-- NO ACTION: The audit trail must survive: a rider that has log entries cannot be deleted.
ALTER TABLE audit_log ADD CONSTRAINT fk_audit_log_rider FOREIGN KEY (rider_id)
  REFERENCES rider (rider_id) ENABLE VALIDATE;

-- ---- Status of the constraints just created ----
SELECT constraint_type AS type, status, validated, COUNT(*) AS how_many
FROM user_constraints WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG')
GROUP BY constraint_type, status, validated ORDER BY constraint_type;
