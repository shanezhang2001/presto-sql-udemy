-- Section 8.1 — Distributions and percentiles
-- Adapted from §12 "Distributions, percentiles, and sketches"

-- 1. Frequency distribution with HISTOGRAM.
WITH distribution AS (
    SELECT HISTOGRAM(category) AS count_by_category
    FROM events
)
SELECT category, event_count
FROM distribution
CROSS JOIN UNNEST(count_by_category) AS u(category, event_count)
ORDER BY event_count DESC;

-- 2. Approximate percentile values: p50, p90, p95, p99 in one pass.
SELECT
    APPROX_PERCENTILE(
        metric_value,
        ARRAY[0.50, 0.90, 0.95, 0.99]
    ) AS percentile_values
FROM measurements;

-- 3. Percentile rank of a value, and value at a quantile, from one digest.
-- QDIGEST_AGG + QUANTILE_AT_VALUE runs on both PrestoDB and Trino
-- (the TDIGEST_AGG form of QUANTILE_AT_VALUE is PrestoDB-only).
WITH distribution AS (
    SELECT
        QDIGEST_AGG(CAST(metric_value AS DOUBLE)) AS metric_digest
    FROM measurements
    WHERE metric_value IS NOT NULL
)
SELECT
    QUANTILE_AT_VALUE(metric_digest, 250.0)
        AS fraction_at_or_below_250,
    100.0 * QUANTILE_AT_VALUE(metric_digest, 250.0)
        AS percentile_rank_for_250,
    VALUE_AT_QUANTILE(metric_digest, 0.95)
        AS p95_metric_value
FROM distribution;
