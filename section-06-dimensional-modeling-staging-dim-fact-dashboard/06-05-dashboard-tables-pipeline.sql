-- Lecture 6.5 — Dashboard tables and the full pipeline
-- Adapted from the book §8 GROUPING SETS example.
-- GRAIN of dash_orders_rollup: one row per rollup level per ds partition.

-- 1) Build all four rollup levels in ONE scan of the fact.
--    Row 5 has a genuine NULL region (unknown) — GROUPING() flags
--    distinguish it from NULLs produced by rollup.
WITH fact_order_line(order_line_id, region, order_month, amount) AS (
    VALUES
        (1, 'west', '2026-08', 10.0),
        (2, 'west', '2026-08', 20.0),
        (3, 'west', '2026-09', 30.0),
        (4, 'east', '2026-09', 40.0),
        (5, NULL,   '2026-09', 50.0)
)
SELECT
    region,
    order_month,
    GROUPING(region) AS region_rolled_up,
    GROUPING(order_month) AS month_rolled_up,
    CASE
        WHEN GROUPING(region) = 0 AND GROUPING(order_month) = 0 THEN 'region x month'
        WHEN GROUPING(region) = 0 THEN 'region only'
        WHEN GROUPING(order_month) = 0 THEN 'month only'
        ELSE 'grand total'
    END AS rollup_level,
    COUNT(*) AS line_count,
    SUM(amount) AS total_amount
FROM fact_order_line
GROUP BY GROUPING SETS (
    (region, order_month),
    (region),
    (order_month),
    ()
)
ORDER BY region_rolled_up, month_rolled_up, region, order_month;

-- 2) Persist as the dash table, partitioned by load date (full rebuild per partition).
--    Prefer explicit GROUPING SETS over ROLLUP here: the month-only level is
--    not reachable by ROLLUP, so the explicit form is the right tool.
--    Production (Hive connector) form:
--      CREATE TABLE dash_orders_rollup
--      WITH (partitioned_by = ARRAY['ds']) AS SELECT ..., '2026-09-18' AS ds ...
--    The memory catalog does not support partitioned_by, so the
--    runnable form below drops the WITH clause (ds stays a column).
DROP TABLE IF EXISTS dash_orders_rollup;
CREATE TABLE dash_orders_rollup AS
WITH fact_order_line(order_line_id, region, order_month, amount) AS (
    VALUES
        (1, 'west', '2026-08', 10.0),
        (2, 'west', '2026-08', 20.0),
        (3, 'west', '2026-09', 30.0),
        (4, 'east', '2026-09', 40.0),
        (5, NULL,   '2026-09', 50.0)
)
SELECT
    region,
    order_month,
    GROUPING(region) AS region_rolled_up,
    GROUPING(order_month) AS month_rolled_up,
    CASE
        WHEN GROUPING(region) = 0 AND GROUPING(order_month) = 0 THEN 'region x month'
        WHEN GROUPING(region) = 0 THEN 'region only'
        WHEN GROUPING(order_month) = 0 THEN 'month only'
        ELSE 'grand total'
    END AS rollup_level,
    COUNT(*) AS line_count,
    SUM(amount) AS total_amount,
    '2026-09-18' AS ds
FROM fact_order_line
GROUP BY GROUPING SETS (
    (region, order_month),
    (region),
    (order_month),
    ()
);

-- 3) What the "revenue by region" chart runs: no scan of the fact, no GROUP BY.
--    Every chart is a filter on the precomputed table.
SELECT region, total_amount
FROM dash_orders_rollup
WHERE ds = '2026-09-18'
  AND rollup_level = 'region only'
  AND region_rolled_up = 0
ORDER BY total_amount DESC;

-- ── Full pipeline, one narrative ──────────────────────────────
-- STAGING: raw row lands append-only, exactly as the source sent it.
-- GATE:    TRY_CAST validation; bad rows -> reject_orders (raw values + load_ts + reason).
-- DIM:     clean row versioned into dim_customer (Type 2: new surrogate key on change).
-- FACT:    row lands at grain "one row per order line", keys + measures only.
-- DASH:    GROUPING SETS pre-aggregates one ds partition of dash_orders_rollup.
-- BI:      charts filter the dash table. Nothing scans staging or the raw fact.
