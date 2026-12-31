-- Section 3, Lecture 3.2 — Multiple metrics in one scan
-- Adapted from the book's "multiple metrics in one scan", "safe ratios",
-- and "behavioral segmentation with HAVING" examples.

-- 1. One GROUP BY, many conditional metrics, plus a NULLIF-guarded ratio.
-- In production, add: WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
-- so Presto prunes partitions before the single scan.
WITH orders(order_id, ds, channel, amount, success_count, failed_count) AS (
    VALUES
        (1, '2026-09-01', 'web', 10.0, 3, 1),
        (2, '2026-09-01', 'app', 20.0, 5, 0),
        (3, '2026-09-01', 'app', 30.0, 2, 2),
        (4, '2026-09-02', 'web', 15.0, 4, 0),
        (5, '2026-09-02', 'app', 25.0, 0, 0)
)
SELECT
    ds,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE channel = 'app') AS app_orders,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount,
    COUNT_IF(amount > 0) AS positive_amount_orders,
    1.0 * SUM(failed_count)
        / NULLIF(SUM(success_count) + SUM(failed_count), 0) AS failure_rate
FROM orders
GROUP BY 1
ORDER BY 1;

-- 2. HAVING tests the group, not the rows:
-- regions with real revenue AND real volume (this demo returns no rows;
-- the COUNT(*) > 10 condition filters them all out).
WITH orders(order_id, region, amount) AS (
    VALUES
        (1, 'north', 500.0),
        (2, 'north', 800.0),
        (3, 'south',  50.0),
        (4, 'south',  30.0)
)
SELECT
    region,
    SUM(amount) AS total_amount,
    COUNT(*) AS order_count
FROM orders
GROUP BY region
HAVING SUM(amount) > 1000
    AND COUNT(*) > 10;

-- 3. Behavioral segmentation: SUM(flag) = COUNT(*) means "exclusively".
-- SUM(flag) = 0 means "never"; SUM(flag) > 0 means "at least once".
WITH rides(user_id, pickup_location, dropoff_location) AS (
    VALUES
        (1, 'airport', 'downtown'),
        (1, 'downtown', 'airport'),
        (2, 'airport', 'downtown'),
        (2, 'mall',    'downtown'),
        (3, 'airport', 'suburb')
)
SELECT user_id
FROM rides
GROUP BY 1
HAVING SUM(
    CASE
        WHEN pickup_location = 'airport' OR dropoff_location = 'airport'
        THEN 1 ELSE 0
    END
) = COUNT(*)
ORDER BY 1;
