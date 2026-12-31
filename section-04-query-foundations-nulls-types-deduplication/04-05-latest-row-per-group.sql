-- Section 4, Lecture 4.5 — Latest-row-per-group selection
-- Adapted from §5 of the book: MAX_BY and the idempotent pipeline pattern.

-- 1. MAX_BY: the one-line arg-max.
-- "The amount from the row with the largest update_ts", per order.
WITH raw_orders(order_id, update_ts, amount) AS (
    VALUES
        (1, TIMESTAMP '2026-09-15 10:00:00', 10.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 12.0),
        (2, TIMESTAMP '2026-09-15 09:00:00', 20.0)
)
SELECT
    order_id,
    MAX_BY(amount, update_ts) AS latest_amount
FROM raw_orders
GROUP BY 1;
-- Result: order 1 -> 12.0, order 2 -> 20.0
-- Notes: MAX_BY ignores NULL values in the first argument.
--        Ties on the ordering argument are unspecified — use ROW_NUMBER()
--        with a unique tiebreaker when ties are possible.

-- 2. Latest customer snapshot: one row per customer, latest update wins.
-- Pull several as-of attributes in a single GROUP BY.
SELECT
    customer_id,
    MAX_BY(segment, update_ts) AS latest_segment,
    MAX_BY(status, update_ts) AS latest_status,
    MAX(update_ts) AS as_of_ts
FROM customers
WHERE ds = '2026-09-15'
GROUP BY 1;

-- 3. The full-row version, when you need every column back:
-- ROW_NUMBER with a unique tiebreaker so the survivor is deterministic.
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY update_ts DESC, amount DESC
        ) AS rn
    FROM staging_orders
    WHERE ds = '2026-09-15'
)
SELECT order_id, customer_id, order_ts, region, channel, status, amount
FROM ranked
WHERE rn = 1;

-- 4. The idempotent pipeline pattern: dedupe on the business key at ingestion
-- so retries and re-runs never double count.
-- Presto/Trino syntax: INSERT INTO ... WITH ... SELECT (the WITH
-- follows the target table). The column list pins the course
-- orders column order. Re-running appends again — in production
-- this pairs with a full-partition overwrite (see below).
INSERT INTO orders
    (order_id, customer_id, amount, ds, region, channel, status, order_ts)
WITH latest AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY order_id
                ORDER BY update_ts DESC
            ) AS rn
        FROM staging_orders
        WHERE ds = '2026-09-15'
    )
    WHERE rn = 1
)
SELECT order_id, customer_id, amount, ds, region, channel, status, order_ts
FROM latest;
-- Combine with full-partition overwrites (§13, partition-aware analytics):
-- each run deterministically recomputes its own partitions, so a
-- failed-then-retried run leaves identical data.
