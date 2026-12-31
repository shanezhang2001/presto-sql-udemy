-- Lecture 5.3 — Running totals and the 7-day moving average
-- Adapted from "Presto SQL for Business Analytics", §0 "Recap: 7-day moving average"
-- and §6 "Moving and cumulative metrics".
--
-- Note: the frame starts short at the edges — the first row averages just itself.
-- ROWS counts rows, not calendar days; densify missing dates before windowing
-- (see the calendar CTE below, from §6 "Create a dense date series").

-- Trailing 7-row average over one row per day, no gaps: 6 PRECEDING + current = 7 days.
WITH daily_revenue(ds, revenue) AS (
    VALUES
        (DATE '2026-09-08', 100.0),
        (DATE '2026-09-09', 120.0),
        (DATE '2026-09-10', 110.0),
        (DATE '2026-09-11', 130.0),
        (DATE '2026-09-12', 90.0),
        (DATE '2026-09-13', 140.0),
        (DATE '2026-09-14', 150.0),
        (DATE '2026-09-15', 160.0)
)
SELECT
    ds,
    revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY ds
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS revenue_7d_avg
FROM daily_revenue
ORDER BY 1;

-- Cumulative total per customer (from §6 "Moving and cumulative metrics").
SELECT
    customer_id,
    order_date,
    daily_amount,
    SUM(daily_amount) OVER (
        PARTITION BY customer_id
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_amount
FROM customer_daily;

-- Dense-date series: fill missing dates BEFORE applying a row-based rolling window.
WITH calendar AS (
    SELECT order_date
    FROM UNNEST(
        SEQUENCE(
            DATE '2026-09-01',
            DATE '2026-09-30',
            INTERVAL '1' DAY
        )
    ) AS u(order_date)
),
daily AS (
    SELECT DATE(order_ts) AS order_date, SUM(amount) AS daily_amount
    FROM orders
    GROUP BY 1
)
SELECT
    c.order_date,
    COALESCE(d.daily_amount, 0) AS daily_amount
FROM calendar c
LEFT JOIN daily d
    ON c.order_date = d.order_date;
