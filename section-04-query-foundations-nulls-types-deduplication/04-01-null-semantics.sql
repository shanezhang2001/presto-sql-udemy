-- Section 4, Lecture 4.1 — NULL semantics in Presto/Trino
-- Adapted from §4 of the book: "NULL and type semantics".
-- Run each statement in turn and inspect the result set.

-- 1. Three-valued logic: every comparison involving NULL is UNKNOWN.
SELECT NULL = NULL AS eq_null, NULL <> 1 AS ne_one;
-- Result: one row, both columns NULL (UNKNOWN displays as NULL).

-- 2. WHERE keeps only TRUE. UNKNOWN is discarded, just like FALSE.
WITH t(a) AS (VALUES (1), (NULL), (3))
SELECT a FROM t WHERE a <> 2;
-- Result: 1, 3. The NULL row evaluates to UNKNOWN and is filtered out.

-- 3. = NULL never matches. Test nullity with IS NULL / IS NOT NULL.
WITH t(a) AS (VALUES (1), (NULL), (3))
SELECT a AS eq_null FROM t WHERE a = NULL;       -- always empty; never do this

WITH t(a) AS (VALUES (1), (NULL), (3))
SELECT a AS is_null FROM t WHERE a IS NULL;      -- the row you meant: NULL

-- 4. Null-safe comparison: IS DISTINCT FROM treats two NULLs as equal.
WITH t(old_status, new_status) AS (
    VALUES
        ('a', 'b'),
        (NULL, 'b'),
        (NULL, NULL),
        ('a', 'a')
)
SELECT
    old_status,
    new_status,
    old_status IS DISTINCT FROM new_status AS changed
FROM t;
-- changed: TRUE, TRUE, FALSE, FALSE. The (NULL, NULL) row is "not changed".

-- 5. The NOT IN null trap: one NULL in the subquery's list empties the result.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (NULL), (103)
)
SELECT order_id
FROM orders
WHERE customer_id NOT IN (SELECT customer_id FROM customers);
-- Result: no rows. Order 2 has no matching customer and should have been returned.
-- Order 2's check: NOT (FALSE OR UNKNOWN OR FALSE) -> NOT UNKNOWN -> UNKNOWN -> filtered out.

-- 6. Null-safe rewrites.
-- 6a. NOT EXISTS: states the intent directly, null-safe. The default choice.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (NULL), (103)
)
SELECT order_id
FROM orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM customers c
    WHERE c.customer_id = o.customer_id
);
-- Result: 2

-- 6b. LEFT JOIN anti-join: equivalent only when the right side is unique on the key.
-- Duplicate right-side keys fan out before the IS NULL filter runs. NOT EXISTS is immune.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (NULL), (103)
)
SELECT o.order_id
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;
-- Result: 2

-- 7. COUNT variants: aggregates ignore NULLs. Know which COUNT you need.
WITH t(customer_id) AS (VALUES (101), (101), (NULL))
SELECT
    COUNT(*) AS star_count,                        -- 3: every row
    COUNT(customer_id) AS column_count,            -- 2: non-null values only
    COUNT(DISTINCT customer_id) AS distinct_count  -- 1: distinct non-null values
FROM t;
-- When a metric drops unexpectedly, check whether the column gained NULLs
-- before suspecting the logic.

-- 8. Null ordering: Presto defaults are ASC -> NULLS LAST and DESC -> NULLS FIRST.
-- State the intent explicitly on every nullable sort.
WITH t(a) AS (VALUES (2), (NULL), (1))
SELECT a FROM t ORDER BY a ASC NULLS LAST;    -- 1, 2, NULL

WITH t(a) AS (VALUES (2), (NULL), (1))
SELECT a FROM t ORDER BY a DESC NULLS FIRST;  -- NULL, 2, 1
