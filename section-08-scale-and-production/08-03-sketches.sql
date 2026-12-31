-- Section 8.3 — Sketches: HyperLogLog for distinct counts
-- Adapted from §12 "Distributions, percentiles, and sketches"
-- Framing: COUNT(DISTINCT) keeps every distinct key in memory; past tens of
-- millions of keys the query dies instead of finishing slowly. Sketches trade a
-- small, bounded error for bounded memory.

-- 1. Store a daily sketch (cast to VARBINARY for normal storage).
SELECT
    ds,
    region,
    CAST(APPROX_SET(customer_id) AS VARBINARY) AS customer_hll
FROM orders
GROUP BY 1, 2;

-- 2. Merge daily sketches into a longer period.
SELECT
    region,
    CARDINALITY(
        MERGE(CAST(customer_hll AS HyperLogLog))
    ) AS approximate_customers
FROM daily_customer_sketches
GROUP BY 1;
