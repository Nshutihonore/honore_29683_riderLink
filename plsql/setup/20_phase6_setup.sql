-- =====================================================================
-- File      : 20_phase6_setup.sql
-- Purpose   : Phase VI set-up: creates HOLIDAYS (public holidays of Rwanda 2026-2027) and DML_AUDIT_LOG (user, date and time, table, operation, ALLOWED or DENIED). Safe to run again.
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

BEGIN EXECUTE IMMEDIATE 'DROP TABLE dml_audit_log PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -942 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE holidays PURGE'; EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -942 THEN RAISE; END IF; END;
/

-- 1. HOLIDAYS: one row per public holiday date.
CREATE TABLE holidays (
  holiday_id    NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_holidays_holiday_id NOT NULL,
  holiday_date  DATE CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name  VARCHAR2(60) CONSTRAINT nn_holidays_holiday_name NOT NULL
) TABLESPACE riderlink_data;
ALTER TABLE holidays ADD CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE holidays ADD CONSTRAINT uq_holidays_holiday_date UNIQUE (holiday_date) USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE holidays ADD CONSTRAINT ck_holidays_holiday_date CHECK (holiday_date = TRUNC(holiday_date));

-- Rwanda public holidays 2026 and 2027 (source: officeholidays.com/countries/rwanda). The dates of Eid depend on the moon
-- and may move by a day or two: the DBA updates them in this table, no code change is needed.
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-01-02', 'New Year (by Presidential Order)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-02-01', 'Heroes'' Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-09', 'Eid Ul Fitr');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-26', 'Good Friday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-03-29', 'Easter Monday');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-04-07', 'Genocide against the Tutsi Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-01', 'Worker''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-05-16', 'Eid El Haj');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-04', 'Liberation Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-07-05', 'Liberation Day (in lieu)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-06', 'Umuganura Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-15', 'Assumption Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-08-16', 'Assumption Day (in lieu)');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES (DATE '2027-12-26', 'Boxing Day');
COMMIT;

-- 2. DML_AUDIT_LOG: one row for every INSERT, UPDATE or DELETE attempt on a protected table.
CREATE TABLE dml_audit_log (
  log_id          NUMBER(10) GENERATED ALWAYS AS IDENTITY CONSTRAINT nn_dml_audit_log_log_id NOT NULL,
  db_user         VARCHAR2(128) CONSTRAINT nn_dml_audit_log_db_user NOT NULL,
  logged_at       TIMESTAMP DEFAULT SYSTIMESTAMP CONSTRAINT nn_dml_audit_log_logged_at NOT NULL,
  table_name      VARCHAR2(30) CONSTRAINT nn_dml_audit_log_table_name NOT NULL,
  operation       VARCHAR2(10) CONSTRAINT nn_dml_audit_log_operation NOT NULL,
  result          VARCHAR2(7)  CONSTRAINT nn_dml_audit_log_result NOT NULL,
  reason          VARCHAR2(10),
  message         VARCHAR2(300),
  rows_affected   NUMBER(10),
  effective_date  DATE
) TABLESPACE riderlink_data;
ALTER TABLE dml_audit_log ADD CONSTRAINT pk_dml_audit_log PRIMARY KEY (log_id) USING INDEX TABLESPACE riderlink_idx;
ALTER TABLE dml_audit_log ADD CONSTRAINT ck_dml_audit_log_operation CHECK (operation IN ('INSERT','UPDATE','DELETE'));
ALTER TABLE dml_audit_log ADD CONSTRAINT ck_dml_audit_log_result CHECK (result IN ('ALLOWED','DENIED'));
ALTER TABLE dml_audit_log ADD CONSTRAINT ck_dml_audit_log_reason CHECK (reason IN ('WEEKDAY','HOLIDAY','OK'));
CREATE INDEX idx_dml_audit_log_logged_at ON dml_audit_log (logged_at) TABLESPACE riderlink_idx;
CREATE INDEX idx_dml_audit_log_user_result ON dml_audit_log (db_user, result) TABLESPACE riderlink_idx;

SELECT COUNT(*) AS holidays_loaded FROM holidays;
SELECT TO_CHAR(holiday_date, 'Dy DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS holiday, holiday_name FROM holidays ORDER BY holiday_date;
SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('HOLIDAYS','DML_AUDIT_LOG') ORDER BY table_name;
