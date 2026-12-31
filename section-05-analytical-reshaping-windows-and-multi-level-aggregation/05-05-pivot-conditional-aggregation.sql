-- Lecture 5.5 — Reshape with conditional aggregation (pivot)
-- Adapted from "Presto SQL for Business Analytics", §7
-- "Start here: pivot with conditional aggregation" and "Unpivot columns into rows".
-- Sample data is inlined so the demo runs standalone.
--
-- Presto has no general PIVOT clause; conditional aggregation is direct when
-- the category list is known.

-- Pivot: rows -> columns with the FILTER clause.
WITH orders(customer_id, channel, amount) AS (
    VALUES
        (101, 'web', 10.0),
        (101, 'app', 20.0),
        (101, 'web', 30.0),
        (102, 'web', 5.0)
)
SELECT
    customer_id,
    SUM(amount) FILTER (WHERE channel = 'web') AS web_amount,
    SUM(amount) FILTER (WHERE channel = 'app') AS app_amount
FROM orders
GROUP BY 1
ORDER BY 1;
-- Customer 102 has no app rows, so app_amount is NULL.
-- Use COALESCE(..., 0) when a zero reads better downstream.

-- Unpivot: columns -> rows with UNNEST over paired arrays.
-- The arrays are paired by position: keep their lengths and order aligned.
WITH metrics AS (
    SELECT 10.0 AS web_amount, 20.0 AS app_amount
)
SELECT metric_name, metric_value
FROM metrics
CROSS JOIN UNNEST(
    ARRAY['web_amount', 'app_amount'],
    ARRAY[web_amount, app_amount]
) AS u(metric_name, metric_value);

-- One-line tricks from §7:
-- Percentage as an average of flags (no separate COUNT needed).
WITH customers(customer_id, age, has_card) AS (
    VALUES
        (1, 17, 1),
        (2, 25, 1),
        (3, 19, 0),
        (4, 31, 1),
        (5, 16, 1)
)
SELECT
    AVG(CASE WHEN age < 20 AND has_card = 1 THEN 1 ELSE 0 END)
        AS young_carded_share
FROM customers;
-- Customers 1 and 5 qualify: 2 of 5 -> 0.4 (AVG of integers returns DOUBLE).

-- Roll a flag up to a coarser grain: MAX = "any", MIN = "all".
WITH accounts(acct_id, customer_id, overdraft_flag) AS (
    VALUES
        (1, 101, 0),
        (2, 101, 1),
        (3, 102, 0),
        (4, 102, 0)
)
SELECT
    customer_id,
    MAX(overdraft_flag) AS ever_overdraft
FROM accounts
GROUP BY 1;
-- Customer 101 -> 1 (flags 0,1); customer 102 -> 0 (flags 0,0).
