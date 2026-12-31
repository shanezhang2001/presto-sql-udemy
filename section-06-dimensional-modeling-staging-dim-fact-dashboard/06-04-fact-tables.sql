-- Lecture 6.4 — Fact tables: the star schema at a declared grain
-- Adapted from the book §8 fact_order_line example.
-- GRAIN: one row per order line.
-- The fact carries surrogate keys + measures. Every grouping word comes from a dim.

-- 1) The star schema: fact joins dims on surrogate keys
WITH dim_customer(customer_key, customer_id, segment) AS (
    VALUES
        (101, 'C-1', 'consumer'),
        (103, 'C-2', 'consumer')
),
dim_product(product_key, product_id, category) AS (
    VALUES
        (201, 'P-1', 'books'),
        (202, 'P-2', 'games')
),
fact_order_line(order_line_id, customer_key, product_key, quantity, amount) AS (
    VALUES
        (1001, 101, 201, 2, 20.0),
        (1002, 101, 202, 1, 15.0),
        (1003, 103, 201, 3, 30.0)
)
SELECT
    c.segment,
    p.category,
    SUM(f.quantity) AS total_quantity,   -- additive: sums everywhere
    SUM(f.amount) AS total_amount        -- additive: sums everywhere
FROM fact_order_line f
JOIN dim_customer c ON f.customer_key = c.customer_key
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY 1, 2
ORDER BY 1, 2;

-- 2) Non-additive measures: aggregate the components, compute the ratio last.
--    Averaging an average (or summing a ratio) is a grain error.
--    SUM(line_margin) / SUM(amount)  -- correct: ratio of sums
--    AVG(line_margin_pct)            -- wrong: average of an average
