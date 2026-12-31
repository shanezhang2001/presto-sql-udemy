-- Section 8.2 — APPROX_PERCENTILE
-- Adapted from §12 "Distributions, percentiles, and sketches"

-- 1. Approximate percentile values in a single pass.
SELECT
    APPROX_PERCENTILE(
        metric_value,
        ARRAY[0.50, 0.90, 0.95, 0.99]
    ) AS percentile_values
FROM measurements;

-- 2. Weighted percentile: the weight must be a positive integer frequency.
-- Document its scale and monitor null weights produced by TRY_CAST.
SELECT
    APPROX_PERCENTILE(
        metric_value,
        TRY_CAST(observation_weight AS BIGINT),
        0.50
    ) AS weighted_median
FROM measurements;

-- 3. Persist the sketch, not the answer (fine-grain storage).
-- QDIGEST is the portable digest here: TDIGEST(DOUBLE) as a cast
-- target is PrestoDB-only (Trino rejects the type name).
SELECT
    ds,
    region,
    CAST(QDIGEST_AGG(CAST(metric_value AS DOUBLE)) AS VARBINARY)
        AS metric_qdigest
FROM measurements
GROUP BY 1, 2;

-- 4. Merge sketches upward, then compute the percentile.
-- Never average precomputed percentiles. Q-digest and t-digest casts
-- are not interchangeable.
SELECT
    region,
    CAST(
        MERGE(CAST(metric_qdigest AS QDIGEST(DOUBLE)))
        AS VARBINARY
    ) AS merged_metric_qdigest
FROM daily_metric_sketches
GROUP BY 1;

-- 5. Exact median from a small frequency table (two-cumulative-sum technique).
-- For large or streaming data, prefer the weighted approx_percentile instead.
WITH numbers(num, frequency) AS (
    VALUES (1, 2), (2, 3), (3, 1), (4, 4)
),
ranked AS (
    SELECT
        num,
        frequency,
        SUM(frequency) OVER (ORDER BY num ASC) AS rk_asc,
        SUM(frequency) OVER (ORDER BY num DESC) AS rk_desc
    FROM numbers
)
SELECT ROUND(AVG(num), 1) AS median
FROM ranked
WHERE frequency >= ABS(rk_asc - rk_desc);
