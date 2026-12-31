-- Section 8.4 — Partition pruning and type mismatches
-- Adapted from §13 "Performance engineering"
-- Book convention: ds is declared VARCHAR. Keep the partition column bare and
-- use plain 'YYYY-MM-DD' string literals on both sides.

-- 1. Direct predicate on the partition column: only matching directories read.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
GROUP BY 1;

-- 2. THE TRAP (do not run as-is): wrapping ds in a function forces per-row
-- evaluation — every partition directory is scanned for the same answer.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE DATE_PARSE(ds, '%Y-%m-%d') = DATE '2026-09-15'
GROUP BY 1;

-- 3. The rewrite: bare column, string literal.
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1;

-- 4. Partition-aware analytics: prunes to the last 7 days of partitions.
SELECT ds, COUNT(*) AS order_count
FROM orders
WHERE ds >= '2026-09-08'
GROUP BY 1;

-- 5. Inspect the plan to verify pruning: TableScan should show only the
-- intended partitions, and exchanges show where data shuffles.
EXPLAIN (TYPE DISTRIBUTED)
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1;

-- 6. Skew diagnosis before treatment: find the hot keys.
SELECT
    join_key,
    COUNT(*) AS row_count
FROM large_fact
WHERE ds = '2026-09-15'
GROUP BY 1
ORDER BY row_count DESC
LIMIT 100;

-- 7. Salt a hot non-null key (dimension must be unique on the key and small).
WITH fact_salted AS (
    SELECT
        *,
        CAST(FLOOR(RANDOM() * 10) AS INTEGER) AS salt
    FROM large_fact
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
