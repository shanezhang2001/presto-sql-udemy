-- Section 3, Lecture 3.5 — ON vs WHERE in an outer join
-- Directly from the book's three examples (a), (b), (c) plus the
-- "filters the left input to one date" preserved-side predicate.
--
-- Shared data for all three:
--   orders:    (1, 101), (2, 102), (3, 103)
--   customers: (101, 'gold'), (103, 'silver')
-- Order 2 has no matching customer.

-- (a) Preserved-side (left) predicate inside ON: matching-only.
--     Three rows in, three rows out — a preserved-side predicate in ON
--     never removes a preserved row.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (103, 'silver')
)
SELECT o.order_id, o.customer_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
    AND o.customer_id > 101;
-- Expected: (1, 101, NULL), (2, 102, NULL), (3, 103, 'silver')

-- (b) Null-supplying (right) predicate inside ON: filters matches, not rows.
--     Order 3's match is rejected by the segment predicate; the row stays NULL.
--     Use this shape when the intent is "keep all left rows, attach
--     gold-segment info only."
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (103, 'silver')
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
    AND c.segment = 'gold';
-- Expected: (1, 'gold'), (2, NULL), (3, NULL)

-- (c) Same predicate in WHERE: silently becomes an inner join.
--     WHERE removes the NULL (unmatched) rows. One row survives.
--     If this IS the intent, write INNER JOIN so the intent is explicit.
WITH orders(order_id, customer_id) AS (
    VALUES (1, 101), (2, 102), (3, 103)
),
customers(customer_id, segment) AS (
    VALUES (101, 'gold'), (103, 'silver')
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.segment = 'gold';
-- Expected: (1, 'gold')

-- (d) A predicate on the preserved side belongs in WHERE (or a CTE):
--     it filters input rows and lets Presto prune partitions.
--     Adapted from the book's Query 14.
SELECT o.order_id, o.customer_id, o.amount, c.segment
FROM orders o
LEFT JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.ds = '2026-09-15'
ORDER BY o.order_id;
