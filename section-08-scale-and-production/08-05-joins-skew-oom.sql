-- Lecture 8.5 — Performance engineering: joins, skew, and OOM
-- Optimize query shape before settings: filter partitions/rows as
-- early as semantics allow, select only needed columns, aggregate
-- each large input to the join grain before joining.

-- 1. Read the plan before tuning anything. EXPLAIN (TYPE
--    DISTRIBUTED) shows stages, TableScans, and exchanges (where
--    data shuffles between workers — the expensive part).
EXPLAIN (TYPE DISTRIBUTED)
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1;

-- 2. Aggregate to the join grain before joining: counts per region
--    from each source, then join the small aggregates.
WITH test_by_region AS (
    SELECT region, COUNT(*) AS test_count
    FROM test_output WHERE ds = '2026-09-15' GROUP BY 1
),
production_by_region AS (
    SELECT region, COUNT(*) AS production_count
    FROM production_output WHERE ds = '2026-09-15' GROUP BY 1
)
SELECT
    COALESCE(t.region, p.region) AS region,
    COALESCE(t.test_count, 0) AS test_count,
    COALESCE(p.production_count, 0) AS production_count
FROM test_by_region t
FULL OUTER JOIN production_by_region p ON t.region = p.region
ORDER BY 1;

-- 3. Skew diagnosis before treatment: key frequencies. A top key
--    holding ~40%+ of rows is your stuck stage. NULL keys count.
SELECT
    join_key,
    COUNT(*) AS row_count,
    100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS pct_of_rows
FROM large_fact
WHERE ds = '2026-09-15'
GROUP BY 1
ORDER BY row_count DESC
LIMIT 100;

-- 4. Null-key pileup check on the probe side.
SELECT
    COUNT(*) AS total_rows,
    COUNT_IF(join_key IS NULL) AS null_key_rows,
    COUNT_IF(join_key = 0) AS sentinel_zero_rows
FROM large_fact
WHERE ds = '2026-09-15';

-- 5. Sentinel safety check: converting 0 to NULL only preserves
--    semantics if the dimension has no real row for 0.
SELECT COUNT(*) AS dimension_rows_for_sentinel
FROM unique_dimension
WHERE join_key = 0;
-- Expected 0 here, so the NULLIF rewrite below is safe. (Where
-- supported, randomize_outer_join_null_key spreads NULL keys.)

-- 6. NULLIF sentinel-to-null outer join: unmatched rows stay,
--    and NULL keys can be randomized instead of piling on one task.
SELECT f.join_key, f.amount, d.label
FROM large_fact f
LEFT JOIN unique_dimension d
    ON NULLIF(f.join_key, 0) = d.join_key
WHERE f.ds = '2026-09-15'
ORDER BY f.amount;

-- 7. Salt a hot non-null key: random salt on the fact, dimension
--    replicated across salt buckets. Only when the dimension is
--    unique on the key and small enough to replicate.
WITH fact_salted AS (
    SELECT
        *,
        CAST(FLOOR(RANDOM() * 10) AS INTEGER) AS salt
    FROM large_fact
    WHERE ds = '2026-09-15'
),
dimension_salted AS (
    SELECT d.*, salt
    FROM unique_dimension d
    CROSS JOIN UNNEST(SEQUENCE(0, 9)) AS u(salt)
)
SELECT f.join_key, d.label, COUNT(*) AS row_count, SUM(f.amount) AS total_amount
FROM fact_salted f
JOIN dimension_salted d
    ON f.join_key = d.join_key
    AND f.salt = d.salt
GROUP BY 1, 2
ORDER BY 1;
-- Same totals as the unsalted join; the hot key's work is spread
-- across ten tasks instead of one.
