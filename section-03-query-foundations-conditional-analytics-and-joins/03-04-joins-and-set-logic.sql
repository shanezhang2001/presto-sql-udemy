-- Lecture 3.4 — Joins and set logic
-- Before every join, write the sentence: "one row per ___" for
-- each input. Duplicate join keys on both sides = many-to-many =
-- multiplied rows.

-- 1. Grain check before joining: 4 rows, 3 distinct customers —
--    this dimension would fan out every order for customer 103.
WITH customers(customer_id) AS (
    VALUES (101), (102), (103), (103)
)
SELECT
    COUNT(*) AS row_count,
    COUNT(DISTINCT customer_id) AS distinct_customer_count
FROM customers;

-- 2. FULL OUTER JOIN reconciliation. Aggregate each source to the
--    join grain first; COALESCE both sides (NULL - 5 is NULL).
WITH test_by_region AS (
    SELECT region, COUNT(*) AS test_count
    FROM test_output
    WHERE ds = '2026-09-15'
    GROUP BY 1
),
production_by_region AS (
    SELECT region, COUNT(*) AS production_count
    FROM production_output
    WHERE ds = '2026-09-15'
    GROUP BY 1
)
SELECT
    COALESCE(t.region, p.region) AS region,
    COALESCE(t.test_count, 0) AS test_count,
    COALESCE(p.production_count, 0) AS production_count,
    COALESCE(t.test_count, 0) - COALESCE(p.production_count, 0) AS difference
FROM test_by_region t
FULL OUTER JOIN production_by_region p
    ON t.region = p.region
ORDER BY 1;

-- 3. Self-join per level + UNION: everyone under the head of the
--    company within three levels. UNION dedupes across branches.
WITH employees(employee_id, manager_id) AS (
    VALUES
        (1, NULL),  -- head of the company
        (2, 1),
        (3, 1),
        (4, 2),
        (5, 2),
        (6, 4)
)
SELECT employee_id FROM employees WHERE manager_id = 1          -- level 1
UNION
SELECT e1.employee_id                                          -- level 2
FROM employees e1
JOIN employees e2 ON e1.manager_id = e2.employee_id
WHERE e2.manager_id = 1
UNION
SELECT e1.employee_id                                          -- level 3
FROM employees e1
JOIN employees e2 ON e1.manager_id = e2.employee_id
JOIN employees e3 ON e2.manager_id = e3.employee_id
WHERE e3.manager_id = 1
ORDER BY 1;
-- Expected: 2, 3, 4, 5, 6.

-- 4. Set operations compare whole rows; both sides need the same
--    column count and compatible types.
WITH morning(customer_id) AS (VALUES (101), (102), (102)),
evening(customer_id) AS (VALUES (102), (103))
SELECT customer_id FROM morning
EXCEPT
SELECT customer_id FROM evening;
-- Expected: 101 (in morning, not evening).

WITH morning(customer_id) AS (VALUES (101), (102), (102)),
evening(customer_id) AS (VALUES (102), (103))
SELECT customer_id FROM morning
INTERSECT
SELECT customer_id FROM evening;
-- Expected: 102 (the overlap).

-- UNION ALL keeps duplicates and skips the dedupe cost: prefer it
-- when inputs cannot overlap (e.g. monthly snapshots).
WITH morning(customer_id) AS (VALUES (101), (102), (102)),
evening(customer_id) AS (VALUES (102), (103))
SELECT customer_id, 'morning' AS src FROM morning
UNION ALL
SELECT customer_id, 'evening' AS src FROM evening
ORDER BY 1, 2;
