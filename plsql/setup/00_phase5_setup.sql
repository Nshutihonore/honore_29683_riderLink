-- =====================================================================
-- File      : 00_phase5_setup.sql
-- Purpose   : Creates the three small objects Phase V needs: APP_CONFIG (settings that may change), RIDER_WORKLOAD_SNAPSHOT (target of the bulk report) and SEQ_ORDER_ID (new order codes). Safe to run again.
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

-- Re-run safety: drop the three objects if they exist (error -942 / -2289 means 'not there yet' and is ignored).
BEGIN EXECUTE IMMEDIATE 'DROP TABLE rider_workload_snapshot PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -942 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE app_config PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -942 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_order_id'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -2289 THEN RAISE; END IF; END;
/

-- 1. APP_CONFIG: business settings that can change without touching the code (design question 3).
CREATE TABLE app_config (
  config_key    VARCHAR2(40)  CONSTRAINT nn_app_config_config_key NOT NULL,
  config_value  VARCHAR2(100) CONSTRAINT nn_app_config_config_value NOT NULL,
  description   VARCHAR2(200)
) TABLESPACE riderlink_data;
ALTER TABLE app_config ADD CONSTRAINT pk_app_config PRIMARY KEY (config_key)
  USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE app_config ADD CONSTRAINT ck_app_config_config_key CHECK (config_key = UPPER(config_key));

INSERT INTO app_config VALUES ('LATE_THRESHOLD_MIN',        '35',  'A delivery that takes more than this many minutes is counted as late.');
INSERT INTO app_config VALUES ('MAX_DELIVERY_MIN',          '180', 'Longest delivery time accepted when an order is completed (minutes).');
INSERT INTO app_config VALUES ('MIN_ORDERS_FOR_RANKING',    '20',  'A rider needs at least this many deliveries to be ranked.');
INSERT INTO app_config VALUES ('SNAPSHOT_BATCH_SIZE',       '100', 'Rows fetched per round trip by BULK COLLECT ... LIMIT in the workload snapshot.');
INSERT INTO app_config VALUES ('DEFAULT_VEHICLE_CONDITION', '2',   'Vehicle condition score used when the dispatcher does not enter one (scale 0 to 3).');
INSERT INTO app_config VALUES ('REPORT_TOP_N',              '10',  'Number of riders printed by the workload report when no number is given.');
COMMIT;

-- 2. RIDER_WORKLOAD_SNAPSHOT: one row per rider per day, written by dispatch_pkg.build_workload_snapshot.
CREATE TABLE rider_workload_snapshot (
  snapshot_id       NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_rider_workload_snapshot_snapshot_id NOT NULL,
  snapshot_date     DATE CONSTRAINT nn_rider_workload_snapshot_snapshot_date NOT NULL,
  rider_id          NUMBER(10) CONSTRAINT nn_rider_workload_snapshot_rider_id NOT NULL,
  active_orders     NUMBER(3) CONSTRAINT nn_rider_workload_snapshot_active_orders NOT NULL,
  delivered_orders  NUMBER(6) CONSTRAINT nn_rider_workload_snapshot_delivered_orders NOT NULL,
  avg_minutes       NUMBER(6,2),
  created_at        TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_rider_workload_snapshot_created_at NOT NULL
) TABLESPACE riderlink_data;
ALTER TABLE rider_workload_snapshot ADD CONSTRAINT pk_rider_workload_snapshot PRIMARY KEY (snapshot_id)
  USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE rider_workload_snapshot ADD CONSTRAINT uq_rider_workload_snapshot_date_rider UNIQUE (snapshot_date, rider_id)
  USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE rider_workload_snapshot ADD CONSTRAINT fk_rider_workload_snapshot_rider FOREIGN KEY (rider_id)
  REFERENCES rider (rider_id);
ALTER TABLE rider_workload_snapshot ADD CONSTRAINT ck_rider_workload_snapshot_active_orders CHECK (active_orders >= 0);
CREATE INDEX idx_rider_workload_snapshot_rider_id ON rider_workload_snapshot (rider_id) TABLESPACE riderlink_idx;

-- 3. SEQ_ORDER_ID: new order codes look like the raw ones (0x + hexadecimal). Starting at 0x100000 keeps them
--    clear of the loaded codes, which are all 0xFFFF or lower.
CREATE SEQUENCE seq_order_id START WITH 1048576 INCREMENT BY 1 NOCACHE;

SELECT config_key, config_value FROM app_config ORDER BY config_key;
SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('APP_CONFIG','RIDER_WORKLOAD_SNAPSHOT') ORDER BY table_name;
