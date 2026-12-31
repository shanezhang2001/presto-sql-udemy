-- Lecture 4.6 — Partition keys and DDL basics
-- A partitioned table stores each partition as its own directory;
-- Presto reads only directories matching your predicates.
-- Partitioning is the single largest lever on scan cost.
-- Rule: cardinality, not the name — hundreds to low thousands of
-- partitions. One partition per user/session/timestamp = thousands
-- of tiny files = slower than unpartitioned.
--
-- This file runs on the memory catalog, which does not support
-- partitioned_by, DELETE, or ADD/RENAME/DROP COLUMN. Production
-- forms are in comments; the runnable memory equivalents sit next
-- to them. Scratch tables are dropped first, so it re-runs cleanly.

-- Pruning in action: bare ds column, plain string literals.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds BETWEEN '2026-09-13' AND '2026-09-15'
GROUP BY 1
ORDER BY 1;

-- Trap 1 (runs, but scans everything in production): wrapping the
-- partition column in a function defeats pruning.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE DATE_PARSE(ds, '%Y-%m-%d') = DATE '2026-09-15'
GROUP BY 1
ORDER BY 1;

-- Trap 2 is a type error, kept as a comment: ds is VARCHAR, and
-- Presto will not implicitly coerce it to DATE.
-- SELECT * FROM orders WHERE ds = DATE '2026-09-15';   -- fails
-- Bare column, string literal:
SELECT COUNT(*) AS n_orders FROM orders WHERE ds = '2026-09-15';

-- ── DDL 1: declare columns, pick the partition key ─────────────
-- Production (Hive connector):
--   CREATE TABLE orders_daily (
--       order_id BIGINT, customer_id BIGINT,
--       amount DECIMAL(12, 2), ds VARCHAR
--   ) WITH (partitioned_by = ARRAY['ds']);
-- Memory-catalog runnable form (same schema, no WITH clause):
DROP TABLE IF EXISTS orders_daily;
CREATE TABLE orders_daily (
    order_id BIGINT, customer_id BIGINT,
    amount DECIMAL(12, 2), ds VARCHAR
);

-- ── DDL 2: CTAS — create from a query (shape + data) ───────────
DROP TABLE IF EXISTS orders_backfill;
CREATE TABLE orders_backfill AS
SELECT order_id, customer_id, amount, ds
FROM orders_staging
WHERE ds = '2026-09-15';

-- ── DDL 3: same shape, no data ─────────────────────────────────
DROP TABLE IF EXISTS orders_empty;
CREATE TABLE orders_empty AS
SELECT * FROM orders_daily WHERE 1 = 0;

-- ── INSERT routes rows by the partition column value ───────────
INSERT INTO orders_daily
SELECT order_id, customer_id, amount, ds
FROM orders_staging
WHERE ds = '2026-09-16';

SELECT ds, COUNT(*) AS n_rows FROM orders_daily GROUP BY 1 ORDER BY 1;

-- ── DELETE: production form, and the portable rewrite ──────────
-- Production (connector-dependent, cannot be undone):
--   DELETE FROM orders_daily WHERE ds = '2026-09-16';
-- Memory catalog has no DELETE: rewrite the table without the
-- partition, then swap names. Same end state, fully portable.
DROP TABLE IF EXISTS orders_daily_new;
CREATE TABLE orders_daily_new AS
SELECT * FROM orders_daily WHERE ds <> '2026-09-16';
DROP TABLE orders_daily;
ALTER TABLE orders_daily_new RENAME TO orders_daily;

SELECT COUNT(*) AS n_rows_after_delete FROM orders_daily;  -- 0

-- ── ALTER: structure changes after creation ────────────────────
-- Production forms (connector-dependent; memory catalog rejects
-- ADD/RENAME/DROP COLUMN on PrestoDB):
--   ALTER TABLE orders_daily ADD COLUMN channel VARCHAR;
--   ALTER TABLE orders_daily RENAME COLUMN channel TO sales_channel;
--   ALTER TABLE orders_daily DROP COLUMN sales_channel;
-- Portable equivalent: recreate with the new shape and copy.
DROP TABLE IF EXISTS orders_daily_v2;
CREATE TABLE orders_daily_v2 AS
SELECT order_id, customer_id, amount, CAST(NULL AS VARCHAR) AS channel, ds
FROM orders_daily;
DROP TABLE orders_daily;
ALTER TABLE orders_daily_v2 RENAME TO orders_daily;

DESCRIBE orders_daily;

-- ── Repartitioning: partitioning cannot be altered in place ────
-- Rename, recreate with the new partitioning, copy back, validate
-- row counts/checksums (lecture 8.6) before dropping the old table.
-- Production recreate adds: WITH (partitioned_by = ARRAY['ds', 'region'])
DROP TABLE IF EXISTS orders_daily_old;
ALTER TABLE orders_daily RENAME TO orders_daily_old;
CREATE TABLE orders_daily (
    order_id BIGINT, customer_id BIGINT, amount DECIMAL(12, 2),
    channel VARCHAR, region VARCHAR, ds VARCHAR
);
INSERT INTO orders_daily
SELECT order_id, customer_id, amount, channel, CAST(NULL AS VARCHAR), ds
FROM orders_daily_old;

SELECT
    (SELECT COUNT(*) FROM orders_daily_old) AS old_rows,
    (SELECT COUNT(*) FROM orders_daily) AS new_rows;
