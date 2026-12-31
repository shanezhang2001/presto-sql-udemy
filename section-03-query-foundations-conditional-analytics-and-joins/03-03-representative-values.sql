-- Lecture 3.3 — Choose a representative value deliberately
-- Every GROUP BY forces a choice of representative value. MIN/MAX
-- pick by sort order, ARBITRARY is unspecified. MAX_BY picks the
-- value from the row where the ordering column is greatest.

WITH orders(order_id, customer_id, region, status, order_ts, amount, update_ts) AS (
    VALUES
        (1, 101, 'north', 'placed',  TIMESTAMP '2026-09-01 09:00:00',  40.0, TIMESTAMP '2026-09-01 09:05:00'),
        (2, 101, 'south', 'shipped', TIMESTAMP '2026-09-03 10:00:00', 120.0, TIMESTAMP '2026-09-03 10:05:00'),
        (3, 101, 'south', 'done',    TIMESTAMP '2026-09-05 11:00:00',  60.0, TIMESTAMP '2026-09-05 11:05:00'),
        (4, 102, 'west',  'placed',  TIMESTAMP '2026-09-02 08:00:00',  90.0, TIMESTAMP '2026-09-02 08:05:00')
)
SELECT
    customer_id,
    MAX_BY(region, update_ts) AS latest_region,
    MAX_BY(order_id, amount, 5) AS five_largest_orders,
    ARRAY_AGG(status ORDER BY order_ts) AS status_history
FROM orders
GROUP BY customer_id
ORDER BY customer_id;
-- Expected: 101 -> 'south', [2, 3, 1], ['placed','shipped','done'];
--           102 -> 'west', [4], ['placed'].
-- MAX(region) would say 'south' here only by alphabetical luck.
-- Always ORDER BY inside ARRAY_AGG, or the order is unspecified.

-- ARBITRARY is only safe when the value is invariant within the
-- group (every row carries the same value). Here segment is
-- invariant per customer in the setup data — say so in a comment.
SELECT
    customer_id,
    ARBITRARY(segment) AS segment_invariant_within_group
FROM customers
GROUP BY 1
ORDER BY 1;

-- MIN_BY is the mirror: value at the smallest ordering value
-- (first-touch region per customer on the real orders table).
SELECT
    customer_id,
    MIN_BY(region, order_ts) AS first_region,
    MAX_BY(region, order_ts) AS latest_region
FROM orders
GROUP BY 1
ORDER BY 1;
