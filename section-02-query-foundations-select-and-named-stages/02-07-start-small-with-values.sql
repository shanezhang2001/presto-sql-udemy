-- Section 2, Lecture 2.7 — Start small with VALUES
-- Adapted from the book's Part I queries and §0 exercises.

-- ── Demo 1: a miniature stand-in table — same column names, tiny enough to
-- verify by hand. Swap the CTE for the real table when the logic is proven.
WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'north', 'web', 10.0),
        (2, 'north', 'app', 20.0),
        (3, 'south', 'web', 15.0)
)
SELECT *
FROM orders;

-- ── Demo 2: prototype an aggregation on the miniature table
WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'north', 'web', 10.0),
        (2, 'north', 'app', 20.0),
        (3, 'south', 'web', 15.0)
)
SELECT region, SUM(amount) AS total_amount
FROM orders
GROUP BY 1
ORDER BY 1;
-- Expected: ('north', 30.0), ('south', 15.0)

-- ── Demo 3: inject the edge cases production hides — NULLs, duplicates
WITH orders(order_id, region, channel, amount) AS (
    VALUES
        (1, 'north', 'web', 10.0),
        (2, 'north', 'app', NULL),     -- NULL amount
        (3, 'south', 'web', 15.0),
        (4, 'south', 'web', 15.0)      -- duplicate pair
)
SELECT
    COUNT(*) AS n_rows,
    COUNT(amount) AS n_amounts,
    SUM(amount) AS total_amount
FROM orders;
-- Expected: n_rows = 4, n_amounts = 3 (NULL ignored), total = 40.0

-- ── Demo 4: scalar subqueries over VALUES — a ratio with no FROM outside
WITH amounts(amount) AS (
    VALUES (15.0), (25.0), (50.0), (10.0)
)
SELECT
    (SELECT AVG(amount) FROM amounts)
        / (SELECT MAX(amount) FROM amounts) AS avg_to_max_ratio;
-- Expected: 0.5  (average 25.0 over max 50.0)

-- WORKFLOW: prototype on 5 hand-picked rows (edge cases included) →
-- verify the output by hand → swap the CTE for the real table.
