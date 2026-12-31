-- Section 2, Lecture 2.1 — SELECT recap: clauses and logical order
-- Adapted from the book's Front-matter queries.
-- Execution order: FROM (1) → WHERE (2) → GROUP BY (3) → HAVING (4)
--                  → SELECT (5) → ORDER BY (6) → LIMIT (7)

-- ── Demo 1: the failing alias (WHERE runs before SELECT)
-- Intentional failure, kept as a comment so the file runs end to end.
-- Uncomment to see the error: total_amount is not visible to WHERE.
-- SELECT region, SUM(amount) AS total_amount
-- FROM orders
-- WHERE total_amount > 20
-- GROUP BY 1;
-- The fix: filter groups in HAVING, which runs after GROUP BY.
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
HAVING SUM(amount) > 20
ORDER BY 2 DESC;

-- ── Demo 2: the same alias works in ORDER BY (runs after SELECT)
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
ORDER BY total_amount DESC;

-- ── Demo 3: positional references
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
ORDER BY 2 DESC;

-- ── Demo 4: WHERE filters rows early; HAVING filters groups after
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'          -- keep only this date's rows
GROUP BY 1
HAVING SUM(amount) > 1000;       -- keep only regions above 1000

-- ── Demo 5: LIMIT is for exploration (peek at grain before aggregating)
SELECT order_id, customer_id, amount
FROM orders
WHERE ds = '2026-09-15'
ORDER BY order_ts DESC
LIMIT 100;

-- ── Demo 6: a query needs no table — probe a function first
SELECT 2 * 3 AS product;

-- ── Demo 7: scalar subqueries compute a ratio with no GROUP BY
-- Each subquery must return exactly one row and one column.
WITH sales(order_id, amount) AS (
    VALUES
        (1, 10.0),
        (2, 20.0),
        (3, 30.0)
)
SELECT
    (SELECT AVG(amount) FROM sales)
        / (SELECT MAX(amount) FROM sales) AS avg_to_max_ratio;

-- ── Demo 8: worked example — trace it through the execution order
WITH orders(order_id, region, status, amount) AS (
    VALUES
        (1, 'north', 'completed', 10.0),
        (2, 'north', 'completed', 40.0),
        (3, 'south', 'pending', 25.0),
        (4, 'south', 'completed', 30.0)
)
SELECT
    region AS sales_region,
    SUM(amount) AS total_amount
FROM orders
WHERE status = 'completed'
GROUP BY 1
HAVING SUM(amount) > 20
ORDER BY 2 DESC
LIMIT 5;
-- FROM reads 4 rows → WHERE keeps 1, 2, 4 → GROUP BY forms
-- north = 50.0 and south = 30.0 → HAVING keeps both → ORDER BY puts north first.
