-- Lecture 1.3 — Why Presto for business analytics
-- Three compounding reasons: one SQL dialect across data sources,
-- interactive speed on big data, and no ETL before you may ask a
-- question. The queries below are the shape of everyday analyst
-- work on this engine: filter on the partition key (ds), aggregate
-- to a declared grain, join a dimension for the grouping words.

-- Revenue by region for one day: partition predicate + GROUP BY.
SELECT region, SUM(amount) AS total_amount, COUNT(*) AS order_count
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
ORDER BY 2 DESC;

-- Join the dimension for segment, aggregate in one scan.
SELECT c.segment, COUNT(*) AS n_orders, SUM(o.amount) AS total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY 1
ORDER BY 1;

-- Conditional metrics without extra scans (Section 3 goes deep).
SELECT
    ds,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE channel = 'web') AS web_orders,
    SUM(amount) FILTER (WHERE status = 'completed') AS completed_amount
FROM orders
GROUP BY 1
ORDER BY 1;
