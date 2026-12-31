-- Lecture 6.1 — Dimensional modeling concepts
-- Four layers, data flows one direction only:
--   STAGING (raw, append-only) -> DIM + FACT -> DASHBOARD
-- Each layer reads only from the layer below. A dashboard never
-- scans the raw fact; a fact never reads raw staging rows.
-- Facts hold measures (numbers); dimensions hold the words you
-- group by. Facts join dims on surrogate keys: the star schema.
-- Every fact table starts with one sentence: the grain.

-- The layers in this repo, with row counts. Grain per layer:
-- staging_orders one row per received record (dupes included),
-- orders one row per order, customers one row per customer,
-- dash_orders_rollup one row per rollup level per ds.
SELECT 'staging_orders' AS layer_table, COUNT(*) AS n_rows FROM staging_orders
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'dash_orders_rollup', COUNT(*) FROM dash_orders_rollup
ORDER BY 1;

-- Grain check on the fact: rows must equal distinct order ids.
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS n_orders
FROM orders;

-- Star-schema preview (built properly in lecture 6.4): measures
-- from the fact, grouping words from the dimension.
SELECT c.segment, COUNT(*) AS n_orders, SUM(o.amount) AS total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY 1
ORDER BY 1;

-- Dashboard layer: charts filter the pre-aggregated table,
-- no GROUP BY, no scan of the fact.
SELECT region, total_amount
FROM dash_orders_rollup
WHERE ds = '2026-09-18'
  AND rollup_level = 'region only'
ORDER BY total_amount DESC;
