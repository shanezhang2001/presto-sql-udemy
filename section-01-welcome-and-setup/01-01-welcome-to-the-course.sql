-- Lecture 1.1 — Welcome to the course
-- Orientation only: run 00-setup first, then this file. If the two
-- queries below return rows, your engine and sample data are ready.
--
-- The course arc: reliable foundations (named stages, conditional
-- analytics, joins with the grain stated up front, NULL/type
-- semantics) -> reshaping (windows, multi-level aggregation) ->
-- dimensional modeling (staging / dim / fact / dashboard) ->
-- complex data (arrays, maps, rows, JSON) -> scale and production
-- (percentiles, sketches, partition pruning, skew, validation).
-- Presto/Trino enforce no primary keys and build no indexes: they
-- will not stop a bad join, they will run it expensively. This
-- course is about queries you can trust, not just queries that run.

-- The engine is alive (a query needs no table).
SELECT 2 * 3 AS product;

-- The sample schema loaded: expect 12 orders, 6 customers.
SELECT
    (SELECT COUNT(*) FROM orders) AS n_orders,
    (SELECT COUNT(*) FROM customers) AS n_customers;
