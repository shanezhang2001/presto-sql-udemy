-- Tables lecture SQL references beyond orders / customers / events.
-- Run after 00_schema.sql and 01_seed_data.sql. Idempotent.
-- Deterministic synthetic rows; columns inferred from the lectures.

-- Staging with a duplicated order_id (lectures 4.4, 4.5, 8.6):
-- order 1 appears twice, the 11:00 row is the latest update.
DROP TABLE IF EXISTS staging_orders;
CREATE TABLE staging_orders (
    order_id BIGINT, customer_id BIGINT, order_ts TIMESTAMP,
    region VARCHAR, channel VARCHAR, status VARCHAR,
    amount DECIMAL(12, 2), raw_amount VARCHAR, raw_ds VARCHAR,
    update_ts TIMESTAMP, ds VARCHAR
);
INSERT INTO staging_orders VALUES
    (1, 101, TIMESTAMP '2026-09-15 09:00:00', 'north', 'web', 'completed', 10.00, '10.00', '2026-09-15', TIMESTAMP '2026-09-15 10:00:00', '2026-09-15'),
    (1, 101, TIMESTAMP '2026-09-15 09:00:00', 'north', 'web', 'completed', 12.00, '12.00', '2026-09-15', TIMESTAMP '2026-09-15 11:00:00', '2026-09-15'),
    (2, 102, TIMESTAMP '2026-09-15 12:00:00', 'north', 'store', 'completed', 20.00, 'bad', '2026-09-15', TIMESTAMP '2026-09-15 12:30:00', '2026-09-15');

-- Reject table for the lecture 6.2 validation gate.
DROP TABLE IF EXISTS reject_orders;
CREATE TABLE reject_orders (
    order_id BIGINT, raw_amount VARCHAR, raw_ds VARCHAR,
    load_ts TIMESTAMP, reject_reason VARCHAR
);

-- Narrow staging shape for the lecture 4.6 DDL demos.
DROP TABLE IF EXISTS orders_staging;
CREATE TABLE orders_staging (
    order_id BIGINT, customer_id BIGINT, amount DECIMAL(12, 2), ds VARCHAR
);
INSERT INTO orders_staging VALUES
    (1, 101, 10.00, '2026-09-15'), (2, 102, 20.00, '2026-09-15'),
    (3, 103, 30.00, '2026-09-16'), (4, 104, 40.00, '2026-09-16');

-- Per-customer daily totals (lecture 5.3 cumulative window).
DROP TABLE IF EXISTS customer_daily;
CREATE TABLE customer_daily (
    customer_id BIGINT, order_date DATE, daily_amount DECIMAL(12, 2)
);
INSERT INTO customer_daily VALUES
    (101, DATE '2026-09-13', 10.00), (101, DATE '2026-09-14', 40.00),
    (101, DATE '2026-09-15', 15.00), (102, DATE '2026-09-13', 20.00),
    (102, DATE '2026-09-14', 55.00), (102, DATE '2026-09-15', 35.00);

-- Map-building inputs (lecture 7.2).
DROP TABLE IF EXISTS regional_channel_counts;
CREATE TABLE regional_channel_counts (
    region VARCHAR, channel VARCHAR, order_count BIGINT
);
INSERT INTO regional_channel_counts VALUES
    ('north', 'web', 3), ('north', 'store', 2), ('south', 'web', 1);

DROP TABLE IF EXISTS metric_rows;
CREATE TABLE metric_rows (metric_map MAP<VARCHAR, DOUBLE>);
INSERT INTO metric_rows VALUES (MAP(ARRAY['clicks', 'views'], ARRAY[10.0, 100.0]));

-- Sparse-map input (lecture 7.4): key 309 is requested but absent.
DROP TABLE IF EXISTS event_metrics;
CREATE TABLE event_metrics (
    entity_id BIGINT, metric_map MAP<BIGINT, DOUBLE>,
    required_keys ARRAY<BIGINT>
);
INSERT INTO event_metrics VALUES
    (1, MAP(ARRAY[101, 205], ARRAY[1.5, 2.5]), ARRAY[101, 205, 309]);

-- Raw staging values (lecture 7.6): one bad number, one empty object.
DROP TABLE IF EXISTS staging;
-- "json_value" is quoted: JSON_VALUE is a reserved function name in Trino.
CREATE TABLE staging (raw_value VARCHAR, "json_value" JSON);
INSERT INTO staging VALUES
    ('42.5', JSON_PARSE('{"a": 1}')),
    ('not-a-number', JSON_PARSE('{}')),
    ('NaN', JSON_PARSE('{"b": 2}'));

-- Users for bitmasks (7.7) and pseudonymization (7.8).
-- flag_mask bits: 1 = email opt-in, 2 = sms opt-in, 4 = premium.
DROP TABLE IF EXISTS users;
CREATE TABLE users (user_id BIGINT, email VARCHAR, flag_mask BIGINT);
INSERT INTO users VALUES
    (1, 'Ann@Example.com ', 5),
    (2, 'bo@example.com', 2),
    (3, 'cy@example.com', NULL),
    (4, 'de@example.com', 7);

DROP TABLE IF EXISTS orders_pseudonymized;
CREATE TABLE orders_pseudonymized (email_token VARCHAR, amount DECIMAL(12, 2));
INSERT INTO orders_pseudonymized VALUES
    ('token-ann', 10.00), ('token-ann', 40.00), ('token-bo', 20.00);

-- Distribution input (lectures 8.1, 8.2). observation_weight is
-- VARCHAR on purpose: the weighted-percentile demo TRY_CASTs it.
DROP TABLE IF EXISTS measurements;
CREATE TABLE measurements (
    metric_value DOUBLE, observation_weight VARCHAR,
    region VARCHAR, ds VARCHAR
);
INSERT INTO measurements VALUES
    (10.0, '1', 'north', '2026-09-15'),
    (50.0, '2', 'north', '2026-09-15'),
    (100.0, '1', 'south', '2026-09-15'),
    (250.0, '3', 'south', '2026-09-15'),
    (500.0, 'bad', 'south', '2026-09-16');

-- Checksum / reconciliation inputs (lectures 3.4, 8.6).
-- Identical on purpose: the byte-parity check must say IDENTICAL.
DROP TABLE IF EXISTS test_output;
CREATE TABLE test_output (
    record_id BIGINT, region VARCHAR, category VARCHAR, status VARCHAR,
    metric_value DOUBLE, amount DECIMAL(12, 2), customer_id BIGINT, ds VARCHAR
);
INSERT INTO test_output VALUES
    (1, 'north', 'a', 'completed', 10.0, 10.00, 101, '2026-09-15'),
    (2, 'south', 'b', 'completed', 20.0, 20.00, 102, '2026-09-15');

DROP TABLE IF EXISTS production_output;
CREATE TABLE production_output (
    record_id BIGINT, region VARCHAR, category VARCHAR, status VARCHAR,
    metric_value DOUBLE, amount DECIMAL(12, 2), customer_id BIGINT, ds VARCHAR
);
INSERT INTO production_output VALUES
    (1, 'north', 'a', 'completed', 10.0, 10.00, 101, '2026-09-15'),
    (2, 'south', 'b', 'completed', 20.0, 20.00, 102, '2026-09-15');

DROP TABLE IF EXISTS orders_enriched;
CREATE TABLE orders_enriched (
    order_id BIGINT, customer_id BIGINT, region VARCHAR,
    amount DECIMAL(12, 2), ds VARCHAR
);
INSERT INTO orders_enriched VALUES
    (1, 101, 'north', 10.00, '2026-09-15'),
    (2, 102, 'north', 20.00, '2026-09-15');

-- Pre-aggregated dashboard table (lectures 5.6, 6.1, 6.5).
-- Lecture 6.5 rebuilds it; this seed lets the chart query run first.
DROP TABLE IF EXISTS dash_orders_rollup;
CREATE TABLE dash_orders_rollup (
    region VARCHAR, order_month VARCHAR,
    region_rolled_up BIGINT, month_rolled_up BIGINT,
    rollup_level VARCHAR, line_count BIGINT,
    total_amount DOUBLE, ds VARCHAR
);
INSERT INTO dash_orders_rollup VALUES
    ('west', NULL, 0, 1, 'region only', 3, 60.0, '2026-09-18'),
    ('east', NULL, 0, 1, 'region only', 1, 40.0, '2026-09-18');

-- Skew demo inputs (lectures 8.4, 8.5): join_key 1 is hot,
-- and NULL keys pile up — the two classic skew shapes.
DROP TABLE IF EXISTS large_fact;
CREATE TABLE large_fact (join_key BIGINT, amount DECIMAL(12, 2), ds VARCHAR);
INSERT INTO large_fact VALUES
    (1, 10.00, '2026-09-15'), (1, 20.00, '2026-09-15'),
    (1, 30.00, '2026-09-15'), (1, 40.00, '2026-09-15'),
    (2, 50.00, '2026-09-15'), (3, 60.00, '2026-09-15'),
    (NULL, 70.00, '2026-09-15'), (NULL, 80.00, '2026-09-15'),
    (0, 90.00, '2026-09-15');

DROP TABLE IF EXISTS unique_dimension;
CREATE TABLE unique_dimension (join_key BIGINT, label VARCHAR);
INSERT INTO unique_dimension VALUES
    (1, 'hot key'), (2, 'normal'), (3, 'normal');

-- Stored sketches (lectures 8.2, 8.3): built from the tables above
-- so the MERGE demos have real sketch bytes to merge.
DROP TABLE IF EXISTS daily_customer_sketches;
CREATE TABLE daily_customer_sketches AS
SELECT
    ds,
    region,
    CAST(APPROX_SET(customer_id) AS VARBINARY) AS customer_hll
FROM orders
GROUP BY 1, 2;

DROP TABLE IF EXISTS daily_metric_sketches;
CREATE TABLE daily_metric_sketches AS
SELECT
    ds,
    region,
    CAST(QDIGEST_AGG(CAST(metric_value AS DOUBLE)) AS VARBINARY)
        AS metric_qdigest
FROM measurements
GROUP BY 1, 2;
