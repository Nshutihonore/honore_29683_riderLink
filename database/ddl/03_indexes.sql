-- =====================================================================
-- File      : 03_indexes.sql
-- Purpose   : Indexes every foreign key, adds a composite, a function-based and a unique function-based index, all in the index tablespace.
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

-- Oracle does not index foreign key columns automatically. Without these indexes, joins are slower and deleting a parent row
-- (especially ON DELETE CASCADE) scans and locks the whole child table.
-- ORDER_ASSIGNMENT.ORDER_ID needs no extra index: it is the first column of the unique index uq_order_assignment_order_id_rider_id.
-- Primary keys and unique constraints already have their own indexes (created in 02_constraints.sql).

-- FK: Foreign key to SERVICE_CITY; speeds 'riders of a city' and parent deletes.
CREATE INDEX idx_rider_city_code ON rider (city_code) TABLESPACE riderlink_idx;
-- FK: Foreign key to RESTAURANT; used by 'orders of a restaurant' and by joins.
CREATE INDEX idx_delivery_order_restaurant_id ON delivery_order (restaurant_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to ORDER_TYPE; used by reports per order type.
CREATE INDEX idx_delivery_order_order_type_id ON delivery_order (order_type_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to AREA_TYPE; ON DELETE SET NULL scans this column.
CREATE INDEX idx_delivery_order_area_type_id ON delivery_order (area_type_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to WEATHER_CONDITION; ON DELETE SET NULL scans this column.
CREATE INDEX idx_delivery_order_weather_id ON delivery_order (weather_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to TRAFFIC_LEVEL; ON DELETE SET NULL scans this column.
CREATE INDEX idx_delivery_order_traffic_id ON delivery_order (traffic_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to RIDER; the capacity rule counts a rider's open assignments by this column.
CREATE INDEX idx_order_assignment_rider_id ON order_assignment (rider_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to VEHICLE_TYPE; used by reports per vehicle.
CREATE INDEX idx_order_assignment_vehicle_type_id ON order_assignment (vehicle_type_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to DELIVERY_ORDER; protects the parent delete from scanning the whole log.
CREATE INDEX idx_audit_log_order_id ON audit_log (order_id) TABLESPACE riderlink_idx;
-- FK: Foreign key to RIDER; same reason.
CREATE INDEX idx_audit_log_rider_id ON audit_log (rider_id) TABLESPACE riderlink_idx;
-- COMPOSITE: Dispatchers filter by day and status together ('today's NEW orders'); one composite index serves both columns.
CREATE INDEX idx_delivery_order_order_date_status ON delivery_order (order_date, status) TABLESPACE riderlink_idx;
-- FUNCTION-BASED: Reports group orders by hour of day; the index lets Oracle use the computed hour without calculating it for every row.
CREATE INDEX idx_delivery_order_order_hour ON delivery_order (TO_CHAR(time_ordered, 'HH24')) TABLESPACE riderlink_idx;
-- UNIQUE FUNCTION-BASED: Users type city names in any case; this unique index makes searches case-insensitive and stops 'Pune' and 'PUNE' being stored as two cities.
CREATE UNIQUE INDEX idx_service_city_upper_city_name ON service_city (UPPER(city_name)) TABLESPACE riderlink_idx;

SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes WHERE table_name IN ('SERVICE_CITY','VEHICLE_TYPE','RESTAURANT','AREA_TYPE','WEATHER_CONDITION','TRAFFIC_LEVEL','ORDER_TYPE','RIDER','DELIVERY_ORDER','ORDER_ASSIGNMENT','AUDIT_LOG') ORDER BY table_name, index_name;
