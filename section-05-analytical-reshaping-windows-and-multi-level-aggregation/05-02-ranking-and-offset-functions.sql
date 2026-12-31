-- Lecture 5.2 — ROW_NUMBER, RANK, LAG and LEAD
-- Ranking: where does this row stand? Offsets: what does the
-- neighbor look like? Ties are where the three rankers differ.

-- ROW_NUMBER 1,2,3,4 (unique); RANK 1,2,2,4 (skips);
-- DENSE_RANK 1,2,2,3 (no skip).
WITH scores(customer_id, amount) AS (
    VALUES (1, 900.0), (2, 700.0), (3, 700.0), (4, 500.0), (5, 300.0)
)
SELECT
    customer_id,
    amount,
    ROW_NUMBER() OVER (ORDER BY amount DESC, customer_id) AS row_number_col,
    RANK() OVER (ORDER BY amount DESC) AS rank_col,
    DENSE_RANK() OVER (ORDER BY amount DESC) AS dense_rank_col
FROM scores
ORDER BY row_number_col;
-- Exactly N rows per group: ROW_NUMBER + filter, with a unique
-- tiebreaker (customer_id above) so the winner is deterministic.

-- Top-2 orders per region, tiebreaker on order_id.
WITH ranked AS (
    SELECT
        region, order_id, amount,
        ROW_NUMBER() OVER (
            PARTITION BY region
            ORDER BY amount DESC, order_id
        ) AS rn
    FROM orders
    WHERE region IS NOT NULL
)
SELECT region, order_id, amount
FROM ranked
WHERE rn <= 2
ORDER BY region, rn;

-- LAG/LEAD: previous/next row inside the partition. First row per
-- partition has no predecessor: LAG returns NULL (or your default).
SELECT
    customer_id,
    order_date,
    daily_amount,
    LAG(daily_amount) OVER (
        PARTITION BY customer_id ORDER BY order_date
    ) AS prev_amount,
    daily_amount - LAG(daily_amount) OVER (
        PARTITION BY customer_id ORDER BY order_date
    ) AS amount_change,
    LEAD(order_date) OVER (
        PARTITION BY customer_id ORDER BY order_date
    ) AS next_order_date
FROM customer_daily
ORDER BY customer_id, order_date;

-- Change detection (the book pattern): IS DISTINCT FROM treats
-- NULLs as comparable, so NULL transitions are not swallowed.
-- Running SUM over the flag turns transitions into period ids —
-- sessionization in one query.
WITH marked AS (
    SELECT
        entity_id,
        event_ts,
        status,
        CASE
            WHEN status IS DISTINCT FROM LAG(status) OVER (
                PARTITION BY entity_id
                ORDER BY event_ts
            ) THEN 1
            ELSE 0
        END AS status_changed
    FROM events
)
SELECT
    *,
    SUM(status_changed) OVER (
        PARTITION BY entity_id
        ORDER BY event_ts
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS status_period_id
FROM marked
ORDER BY entity_id, event_ts;
