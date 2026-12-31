-- Lecture 2.3 — Basic joins primer
-- A join matches rows on a join key. The four types differ only in
-- which unmatched rows survive. Three orders, two customers:
-- order 3 has no matching customer.

-- INNER JOIN (plain JOIN): only rows matching on both sides.
WITH orders(order_id, customer_id, amount) AS (
    VALUES (1, 101, 10.00), (2, 102, 20.00), (3, 103, 30.00)
),
customers(customer_id, name) AS (
    VALUES (101, 'Ann'), (102, 'Bo')
)
SELECT o.order_id, c.name, o.amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY 1;
-- Expected: (1, 'Ann', 10.00), (2, 'Bo', 20.00). Order 3 dropped.

-- LEFT JOIN: every left row; missing right side becomes NULL.
WITH orders(order_id, customer_id, amount) AS (
    VALUES (1, 101, 10.00), (2, 102, 20.00), (3, 103, 30.00)
),
customers(customer_id, name) AS (
    VALUES (101, 'Ann'), (102, 'Bo')
)
SELECT o.order_id, c.name, o.amount
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
ORDER BY 1;
-- Expected: 3 rows; order 3 with NULL name.

-- RIGHT JOIN: mirror image (every right row). Analysts usually
-- swap the tables and write LEFT JOIN so pipelines read L-to-R.
WITH orders(order_id, customer_id, amount) AS (
    VALUES (1, 101, 10.00), (2, 102, 20.00), (3, 103, 30.00)
),
customers(customer_id, name) AS (
    VALUES (101, 'Ann'), (102, 'Bo'), (104, 'De')
)
SELECT o.order_id, c.name, o.amount
FROM orders o
RIGHT JOIN customers c ON o.customer_id = c.customer_id
ORDER BY c.name;
-- Expected: Ann, Bo, and De with NULL order columns.

-- FULL OUTER JOIN: everything from both sides — the reconciliation
-- tool. NULL marks rows existing in only one system.
WITH orders(order_id, customer_id, amount) AS (
    VALUES (1, 101, 10.00), (2, 102, 20.00), (3, 103, 30.00)
),
customers(customer_id, name) AS (
    VALUES (101, 'Ann'), (102, 'Bo'), (104, 'De')
)
SELECT o.order_id, c.name, o.amount
FROM orders o
FULL OUTER JOIN customers c ON o.customer_id = c.customer_id
ORDER BY COALESCE(o.order_id, 99), c.name;

-- Fan-out preview: a duplicate right-side key multiplies left rows.
-- A LEFT JOIN with a UNIQUE right side never fans out.
WITH left_t(id, val) AS (
    VALUES (1, 'a'), (2, 'b')
),
right_dup(id, tag) AS (
    VALUES (1, 'x'), (1, 'y'), (2, 'z')     -- id = 1 repeats on the right
)
SELECT l.id, l.val, r.tag
FROM left_t l
INNER JOIN right_dup r ON l.id = r.id
ORDER BY 1, 2, 3;
-- Expected: id 1 twice. State each side's grain before joining.
