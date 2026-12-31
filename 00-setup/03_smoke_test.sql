-- ============================================================
-- Presto & Trino SQL for Business Analytics — Section 1
-- Lecture 1.6: Environment smoke test
-- ============================================================
-- Run these in order after the 00-setup files (or lecture 1.5).
-- Each query states its expected result. If all five pass, your
-- environment is good: engine running, schema loaded, grain valid.
-- ============================================================

-- ── Test 1: the engine is alive ──────────────────────────────
-- Queries without FROM are valid in Presto/Trino.
-- Expected: one row, product = 6.
SELECT 2 * 3 AS product;

-- ── Test 2: the sample schema loaded ─────────────────────────
-- Expected: n_orders = 12, n_customers = 6.
SELECT COUNT(*) AS n_orders FROM orders;
SELECT COUNT(*) AS n_customers FROM customers;

-- ── Test 3: the grain holds ──────────────────────────────────
-- One row per order means these two numbers must match.
-- Expected: n_rows = 12, n_unique_orders = 12.
SELECT COUNT(*) AS n_rows,
       COUNT(DISTINCT order_id) AS n_unique_orders
FROM orders;

-- ── Test 4: filter on the partition key + aggregate ──────────
-- Exercises WHERE on ds, SUM, an alias, positional GROUP BY,
-- and ORDER BY on the alias.
-- Expected (ORDER BY total_amount DESC):
--   region | total_amount
--   south  | 210.00
--   north  |  50.00
--   east   |  48.00
SELECT region, SUM(amount) AS total_amount
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
ORDER BY 2 DESC;

-- ── Test 5: join both tables, aggregate by segment ───────────
-- Expected (ORDER BY segment ASC; Presto default ASC → NULLS LAST):
--   segment | n_orders | total_amount
--   gold    |        5 | 185.00
--   silver  |        5 | 255.00
--   NULL    |        2 | 118.00
SELECT c.segment, COUNT(*) AS n_orders, SUM(o.amount) AS total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY 1
ORDER BY 1;
