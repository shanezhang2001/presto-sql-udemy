-- Section 4, Lecture 4.4 — Deduplication with ROW_NUMBER
-- Adapted from §5 of the book: "Deduplication and latest-row selection".

-- 1. Diagnose duplicates before removing them. Never dedupe blindly.
-- (Uses the neutral sample schema: orders partitioned by ds.)
SELECT order_id, COUNT(*) AS row_count
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
HAVING COUNT(*) > 1
ORDER BY row_count DESC;
-- If the supposed unique key repeats, decide which row is correct
-- (latest update, highest priority source, first event) BEFORE writing the dedupe.
-- Deduplication is a business decision, not a cleanup step.

-- 2. The canonical dedup: deterministic ROW_NUMBER, with a unique tiebreaker.
WITH raw_orders(order_id, update_ts, amount) AS (
    VALUES
        (1, TIMESTAMP '2026-09-15 10:00:00', 10.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 12.0),
        (1, TIMESTAMP '2026-09-15 12:00:00', 99.0),
        (2, TIMESTAMP '2026-09-15 09:00:00', 20.0)
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY update_ts DESC, amount DESC
        ) AS rn
    FROM raw_orders
)
SELECT order_id, update_ts, amount
FROM ranked
WHERE rn = 1
ORDER BY order_id;
-- Winner for order 1: 2026-09-15 12:00:00 | 99.0
-- update_ts DESC picks the latest update; amount DESC breaks the tie deterministically.
-- Without the tiebreaker, either 12:00 row could win — and different runs could
-- pick different ones.

-- 3. The same pattern against a real staging table: keep the latest row per business key.
WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY update_ts DESC, amount DESC
        ) AS rn
    FROM staging_orders
    WHERE ds = '2026-09-15'
)
SELECT order_id, customer_id, order_ts, region, channel, status, amount
FROM ranked
WHERE rn = 1;

-- 4. Dedupe the dimension BEFORE joining: duplicate right-side keys fan out.
WITH unique_customers AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY update_ts DESC
            ) AS rn
        FROM customers
        WHERE ds = '2026-09-15'
    )
    WHERE rn = 1
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN unique_customers c
    ON o.customer_id = c.customer_id;
-- Deduping each input to the join grain before joining is cheaper than
-- debugging a multiplied fact table afterward.
