-- Lecture 1.4 — How to get the most from this course
-- Work the sections in order; type every demo yourself instead of
-- watching. Each lecture file in this repo is runnable top to
-- bottom after 00-setup. The working method, as queries:

-- 1. State the grain before you query: one row per order here.
--    COUNT(*) must equal COUNT(DISTINCT key).
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS n_unique_orders
FROM orders;

-- 2. Start small: prototype on VALUES you can verify by hand,
--    then swap in the real table (lecture 2.7).
WITH sample(order_id, amount) AS (
    VALUES (1, 10.0), (2, 20.0), (3, NULL)
)
SELECT COUNT(*) AS n_rows, COUNT(amount) AS n_amounts, SUM(amount) AS total
FROM sample;

-- 3. Filter on the partition key with a bare column and a plain
--    string literal (lectures 4.6 and 8.4 explain why).
SELECT order_id, customer_id, amount
FROM orders
WHERE ds = '2026-09-15'
ORDER BY order_id;
