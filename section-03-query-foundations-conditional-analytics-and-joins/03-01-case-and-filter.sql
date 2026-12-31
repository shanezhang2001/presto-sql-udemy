-- Section 3, Lecture 3.1 — Conditional analytics: CASE and FILTER
-- Adapted from the book's "CASE for categories and flags" and
-- "multiple metrics in one scan" examples.

-- 1. CASE: categorize amounts into bands (NULL checked first,
--    most specific to least specific, explicit fallback).
WITH orders(order_id, customer_id, amount) AS (
    VALUES
        (1, 101, 10.0),
        (2, 102,  NULL),
        (3, 103, 60.0),
        (4, 104, 250.0)
)
SELECT
    customer_id,
    CASE
        WHEN amount IS NULL THEN 'unknown'
        WHEN amount < 25 THEN 'small'
        WHEN amount < 100 THEN 'medium'
        ELSE 'large'
    END AS order_size
FROM orders
ORDER BY customer_id;

-- 2. FILTER: one scan, many conditional metrics.
-- WHERE prunes rows before aggregation; FILTER picks rows per aggregate.
WITH orders(order_id, ds, channel, amount) AS (
    VALUES
        (1, '2026-09-01', 'web', 10.0),
        (2, '2026-09-01', 'app', 20.0),
        (3, '2026-09-01', 'app', 30.0),
        (4, '2026-09-02', 'app', 15.0),
        (5, '2026-09-02', 'web', 25.0)
)
SELECT
    ds,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE channel = 'app') AS app_orders,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount,
    COUNT_IF(amount > 0) AS positive_amount_orders
FROM orders
GROUP BY 1
ORDER BY 1;
