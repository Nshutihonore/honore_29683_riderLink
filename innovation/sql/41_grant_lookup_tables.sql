-- File: 41_grant_lookup_tables.sql
-- Student: NAYIHIKI Nshuti Honore | ID 29683 | Group: wed | Project: RiderLink
-- Purpose: let the dispatcher role read the service_city lookup table (needed by the app form).
-- Run as: honore_admin in wed_29683_honore_riderlink_db
GRANT SELECT ON service_city TO riderlink_dispatcher;
