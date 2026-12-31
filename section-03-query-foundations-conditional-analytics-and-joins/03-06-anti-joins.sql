-- Section 3, Lecture 3.6 — Anti-joins: NOT EXISTS vs LEFT JOIN
-- Adapted from the book's Query 13, Query 25, Query 26, Query 27.
-- Verified rule: LEFT JOIN fans out on duplicate right-side keys;
-- NOT EXISTS is immune to that fan-out.

-- 1. NOT EXISTS: null-safe, fan-out-immune, states the intent directly.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (102)
)
SELECT o.*
FROM orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM customers c
    WHERE c.customer_id = o.customer_id
);
-- Expected: order 3 only.

-- 2. The NOT IN null trap: the subquery contains a NULL, so the result
--    is empty — every row is dropped, silently. Avoid NOT IN when the
--    subquery can contain NULLs.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id) AS (
    VALUES (101), (NULL), (103)
)
SELECT order_id
FROM orders
WHERE customer_id NOT IN (SELECT customer_id FROM customers);
-- Expected: zero rows (correct answer would be orders 1 and 2).

-- 3. NOT EXISTS on the same data returns the correct answer.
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
-- Expected: orders 1 and 2.

-- 4. LEFT JOIN anti-join: equivalent ONLY when the right side is unique
--    on the key. Against a duplicated right side, the LEFT JOIN itself
--    multiplies rows (order 1 matches twice) even though the IS NULL
--    filter still lands on the right answer here.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers_dup(customer_id) AS (
    VALUES (101), (101), (102)
)
SELECT o.order_id
FROM orders o
LEFT JOIN customers_dup c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;
-- Expected: order 3 only.

-- 5. NOT EXISTS against the duplicated right side: same answer, and
--    existence cannot fan out no matter how many duplicates match.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers_dup(customer_id) AS (
    VALUES (101), (101), (102)
)
SELECT o.order_id
FROM orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM customers_dup c
    WHERE c.customer_id = o.customer_id
);
-- Expected: order 3 only.
