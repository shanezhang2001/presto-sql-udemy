-- Lecture 6.2 — Staging tables: the validation gate
-- Adapted from the book §8 staging_orders example.
-- Staging is append-only: store what the source sent, exactly as sent.
-- This query is the gate: only rows that survive it merge downstream.

-- 1) The gate: find rows with an unparseable measure or an impossible date
WITH staging_orders(order_id, raw_amount, raw_ds) AS (
    VALUES
        (1, '10.50', '2026-09-15'),
        (2, 'N/A',   '2026-09-15'),
        (3, '7.25',  '2026-15-09')
)
SELECT
    order_id,
    raw_amount,
    raw_ds,
    TRY_CAST(raw_amount AS DECIMAL(10,2)) AS amount,
    TRY_CAST(raw_ds AS DATE) AS ds
FROM staging_orders
WHERE TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NULL
   OR TRY_CAST(raw_ds AS DATE) IS NULL;

-- 2) The reject pattern (run BEFORE the merge):
-- same validation query, INSERT INTO reject_orders instead of SELECT.
-- Keeps the raw values, the load timestamp, and the reason each check failed.
INSERT INTO reject_orders (order_id, raw_amount, raw_ds, load_ts, reject_reason)
WITH staging_orders(order_id, raw_amount, raw_ds) AS (
    VALUES
        (1, '10.50', '2026-09-15'),
        (2, 'N/A',   '2026-09-15'),
        (3, '7.25',  '2026-15-09')
)
SELECT
    order_id,
    raw_amount,
    raw_ds,
    CAST(CURRENT_TIMESTAMP AS TIMESTAMP) AS load_ts,  -- CURRENT_TIMESTAMP is timestamptz on PrestoDB
    CASE
        WHEN TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NULL THEN 'bad_amount'
        ELSE 'bad_date'
    END AS reject_reason
FROM staging_orders
WHERE TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NULL
   OR TRY_CAST(raw_ds AS DATE) IS NULL;

SELECT order_id, raw_amount, raw_ds, reject_reason
FROM reject_orders
ORDER BY order_id;

-- 3) The merge (only clean rows): everything that passed the gate moves on.
-- INSERT INTO fact_order_line (...)
-- SELECT ... FROM staging_orders
-- WHERE TRY_CAST(raw_amount AS DECIMAL(10,2)) IS NOT NULL
--   AND TRY_CAST(raw_ds AS DATE) IS NOT NULL;
