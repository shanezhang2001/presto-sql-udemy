-- Lecture 5.6 — Multi-level aggregation: GROUPING SETS, ROLLUP, CUBE
-- Adapted from "Presto SQL for Business Analytics", §7
-- "GROUPING SETS for subtotals in one scan" and "ROLLUP and CUBE",
-- plus the §8 dashboard-table pattern ("GROUPING SETS: one dash table, every rollup level").

-- GROUPING SETS: detail + subtotals + grand total in one scan.
-- A grouping bit is 0 when the column participates in that level, 1 when rolled up.
-- Bits go right-to-left over the arguments: for GROUPING(region, channel),
-- (region) -> 1, (channel) -> 2, () -> 3.
WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'west', 'app', 100),
        (2, 'west', 'web', 200),
        (3, 'east', 'app', 300)
)
SELECT
    region,
    channel,
    SUM(amount) AS total_amount,
    GROUPING(region, channel) AS grouping_bitmap
FROM orders
GROUP BY GROUPING SETS (
    (region, channel),
    (region),
    (channel),
    ()
);

-- ROLLUP: the hierarchy shorthand. ROLLUP(region, channel) =
-- (region, channel), (region), (). Order NULLs last so subtotals trail their detail.
WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'west', 'app', 100),
        (2, 'west', 'web', 200),
        (3, 'east', 'app', 300)
)
SELECT region, channel, SUM(amount) AS total_amount
FROM orders
GROUP BY ROLLUP(region, channel)
ORDER BY region NULLS LAST, channel NULLS LAST;

-- CUBE(region, channel) produces every combination, including (channel).
-- Prefer explicit GROUPING SETS when only a few subtotal levels are useful.

-- Dashboard-table pattern (§8): one scan builds a labeled rollup table;
-- chart queries then filter on rollup_level with no GROUP BY.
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

-- What the "revenue by region" chart runs against the materialized table:
SELECT region, total_amount
FROM dash_orders_rollup
WHERE ds = '2026-09-18'
  AND rollup_level = 'region only'
  AND region_rolled_up = 0
ORDER BY total_amount DESC;
