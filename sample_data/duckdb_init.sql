-- Load Aampe sample data into DuckDB tables.
-- Usage: duckdb < duckdb_init.sql
--    or: duckdb my.db < duckdb_init.sql  (to persist)

CREATE TABLE IF NOT EXISTS aampe_message_events AS
  SELECT * FROM 'aampe_message_events.parquet';

CREATE TABLE IF NOT EXISTS aampe_message_attempts AS
  SELECT * FROM 'aampe_message_attempts.parquet';

CREATE TABLE IF NOT EXISTS aampe_contact_profiles AS
  SELECT * FROM 'aampe_contact_profiles.parquet';

CREATE TABLE IF NOT EXISTS aampe_contact_events_partial AS
  SELECT * FROM 'aampe_contact_events_partial.parquet';

SELECT
  'aampe_message_events' AS table_name, COUNT(*) AS rows FROM aampe_message_events
UNION ALL SELECT
  'aampe_message_attempts', COUNT(*) FROM aampe_message_attempts
UNION ALL SELECT
  'aampe_contact_profiles', COUNT(*) FROM aampe_contact_profiles
UNION ALL SELECT
  'aampe_contact_events_partial', COUNT(*) FROM aampe_contact_events_partial;
