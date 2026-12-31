-- Section 2, Lecture 2.5 — COUNT variants, DISTINCT vs GROUP BY, APPROX
-- Adapted from the book's Front-matter queries.

-- ── Demo 1: four counts, four different questions
WITH t(a, b) AS (
    VALUES ('x', 1), ('x', 1), ('y', 2), (NULL, 3)
)
SELECT
    COUNT(1) AS n_rows,                                  -- = COUNT(*): every row
    COUNT(a) AS n_a,                                    -- non-NULL values of a
    COUNT(DISTINCT a) AS n_unique_a,                    -- distinct non-NULL values
    COUNT(DISTINCT CONCAT(a, '-', CAST(b AS VARCHAR))) AS n_unique_pairs
FROM t;
-- Expected: 4 | 3 | 2 | 2
-- The NULL row contributes no pair: CONCAT propagates NULL.

-- ── Demo 2: SELECT DISTINCT equals GROUP BY over the same columns
SELECT DISTINCT region, channel FROM orders;
-- SELECT region, channel FROM orders GROUP BY 1, 2;
-- Both return the same rows. Use DISTINCT for distinct values alone;
-- use GROUP BY when you also compute aggregates per group.

-- ── Demo 3: sketch functions for large data
SELECT
    APPROX_DISTINCT(customer_id) AS approx_customers,
    APPROX_PERCENTILE(amount, 0.5) AS approx_median_amount
FROM orders;
-- APPROX_DISTINCT: constant memory, small bounded error, no full shuffle.
-- APPROX_PERCENTILE: no full sort. Use the exact versions when the data is
-- small or the answer must be exact.
