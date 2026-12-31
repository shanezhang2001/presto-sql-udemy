-- Lecture 6.3 — Dimension tables: Type 2 slowly changing dimension
-- Adapted from the book §8 dim_customer example.
-- Grain: one row per customer version (natural key x effective date range).
-- Join on the surrogate customer_key, never on the source system's customer_id.

-- 1) The Type 2 dimension: C-1 moved from consumer to business on 2026-09-01.
--    The old version is closed out, not deleted.
WITH dim_customer(customer_key, customer_id, segment, effective_date, end_date, is_current) AS (
    VALUES
        (101, 'C-1', 'consumer', DATE '2026-01-01', DATE '2026-08-31', false),
        (102, 'C-1', 'business', DATE '2026-09-01', DATE '9999-12-31', true),
        (103, 'C-2', 'consumer', DATE '2026-01-01', DATE '9999-12-31', true)
)
SELECT customer_key, customer_id, segment, effective_date, end_date, is_current
FROM dim_customer
ORDER BY customer_key;

-- 2) Reading mode A: current state (today's reporting). Fast path.
WITH dim_customer(customer_key, customer_id, segment, effective_date, end_date, is_current) AS (
    VALUES
        (101, 'C-1', 'consumer', DATE '2026-01-01', DATE '2026-08-31', false),
        (102, 'C-1', 'business', DATE '2026-09-01', DATE '9999-12-31', true),
        (103, 'C-2', 'consumer', DATE '2026-01-01', DATE '9999-12-31', true)
)
SELECT customer_id, segment
FROM dim_customer
WHERE is_current
ORDER BY customer_id;

-- 3) Reading mode B: point in time. An August order joins the version whose
--    range covers the event date, so it reports under 'consumer' even though
--    C-1 is 'business' today. Same for September: key 102, 'business'.
WITH dim_customer(customer_key, customer_id, segment, effective_date, end_date, is_current) AS (
    VALUES
        (101, 'C-1', 'consumer', DATE '2026-01-01', DATE '2026-08-31', false),
        (102, 'C-1', 'business', DATE '2026-09-01', DATE '9999-12-31', true)
),
order_events(order_id, customer_id, order_date) AS (
    VALUES
        (9001, 'C-1', DATE '2026-08-20'),
        (9002, 'C-1', DATE '2026-09-05')
)
SELECT o.order_id, o.order_date, d.customer_key, d.segment
FROM order_events o
JOIN dim_customer d
  ON d.customer_id = o.customer_id
 AND o.order_date BETWEEN d.effective_date AND d.end_date
ORDER BY o.order_id;

-- Presto caveat: in-place UPDATE and MERGE are connector-dependent.
-- The portable Type 2 load is INSERT-only: write the new version rows and
-- close out old versions by rewriting the affected partition, never by
-- updating rows in place.
