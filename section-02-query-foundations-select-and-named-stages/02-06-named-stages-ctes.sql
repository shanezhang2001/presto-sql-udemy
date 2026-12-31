-- Section 2, Lecture 2.6 — Build queries in named stages: CTEs
-- Adapted from the book's Part I queries and §1 exercises.

-- ── Demo 1: the named-stages pipeline — scan narrowly, then aggregate to a grain
WITH filtered_orders AS (
    SELECT
        order_id,
        customer_id,
        order_ts,
        amount
    FROM orders
    WHERE ds BETWEEN '2026-09-01' AND '2026-09-07'
        AND status = 'completed'
),
customer_daily AS (
    SELECT
        customer_id,
        DATE(order_ts) AS order_date,
        SUM(amount) AS daily_amount
    FROM filtered_orders
    GROUP BY 1, 2
)
SELECT *
FROM customer_daily;

-- ── Demo 2: how CTEs work — filter stage, then aggregate stage
WITH filtered_orders AS (
    SELECT order_id, customer_id, amount
    FROM orders
    WHERE ds = '2026-09-15'
        AND status = 'completed'
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount
    FROM filtered_orders
    GROUP BY 1
)
SELECT *
FROM per_customer
ORDER BY total_amount DESC;

-- ── Demo 3: worked example with an explicit column list on the CTE
WITH completed(order_id, customer_id, amount) AS (
    VALUES
        (1, 101, 10.0),
        (2, 102, 20.0),
        (3, 101, 30.0)
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount
    FROM completed
    GROUP BY 1
)
SELECT customer_id, total_amount
FROM per_customer
ORDER BY customer_id;
-- Expected: (101, 40.0), (102, 20.0)

-- ── Demo 4: CTE chaining is directional — this FAILS
-- filtered references per_customer, which is defined AFTER it.
-- Intentional failure, kept as a comment so the file runs end to end.
-- WITH orders(customer_id, amount) AS (
--     VALUES (101, 10.0), (102, 20.0), (101, 30.0)
-- ),
-- filtered AS (
--     SELECT customer_id FROM per_customer WHERE total_amount > 30
-- ),
-- per_customer AS (
--     SELECT customer_id, SUM(amount) AS total_amount FROM orders GROUP BY 1
-- )
-- SELECT customer_id FROM filtered ORDER BY 1;

-- ── Demo 5: fixed by reordering — later CTEs see earlier ones
WITH orders(customer_id, amount) AS (
    VALUES (101, 10.0), (102, 20.0), (101, 30.0)
),
per_customer AS (
    SELECT customer_id, SUM(amount) AS total_amount FROM orders GROUP BY 1
),
filtered AS (
    SELECT customer_id FROM per_customer WHERE total_amount > 30
)
SELECT customer_id FROM filtered ORDER BY 1;
-- Expected: 101

-- NOTE: a CTE improves readability but does not guarantee materialization.
-- If an expensive CTE is referenced several times, Presto may repeat the
-- work. Use a staging table when reuse is substantial.
