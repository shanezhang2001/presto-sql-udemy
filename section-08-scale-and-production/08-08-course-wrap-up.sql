-- Lecture 8.8 — Course wrap-up and next steps
-- The full arc in four queries: named stages + conditional
-- analytics, deterministic dedup, windows, and complex types —
-- then validate byte-for-byte before you trust any of it.
-- Next steps: the companion book repo (same schema, chapter SQL)
-- https://github.com/shanezhang2001/presto-sql — and your own
-- tables: state the grain, check it, filter the partition key.

-- 1. Named stages + conditional metrics in one scan.
WITH filtered AS (
    SELECT order_id, customer_id, channel, status, amount
    FROM orders
    WHERE ds = '2026-09-15'
),
per_customer AS (
    SELECT
        customer_id,
        COUNT(*) AS order_count,
        SUM(amount) FILTER (WHERE status = 'completed') AS completed_amount,
        COUNT(*) FILTER (WHERE channel = 'web') AS web_orders
    FROM filtered
    GROUP BY 1
)
SELECT * FROM per_customer ORDER BY customer_id;

-- 2. Deterministic latest-row-per-group (unique tiebreaker).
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
SELECT order_id, customer_id, amount, update_ts
FROM ranked
WHERE rn = 1
ORDER BY order_id;

-- 3. Window: running total per customer.
SELECT
    customer_id,
    order_date,
    daily_amount,
    SUM(daily_amount) OVER (
        PARTITION BY customer_id
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_amount
FROM customer_daily
ORDER BY customer_id, order_date;

-- 4. Complex types without exploding the parent grain.
SELECT
    entity_id,
    CARDINALITY(values_array) AS n_values,
    ANY_MATCH(items, item -> item.status = 'completed') AS has_completed_item
FROM events
ORDER BY entity_id, event_ts;

-- 5. Validation habit: grain holds, counts reconcile.
SELECT
    COUNT(*) AS n_rows,
    COUNT(DISTINCT order_id) AS n_unique_orders,
    COUNT_IF(region IS NULL) AS null_region_rows
FROM orders;
