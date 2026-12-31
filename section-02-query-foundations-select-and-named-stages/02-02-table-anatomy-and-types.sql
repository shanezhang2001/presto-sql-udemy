-- Lecture 2.2 — Table anatomy and basic data types
-- A table is a named set of rows sharing the same columns; each
-- column declares one type. Grain = what one row means:
-- orders one row per order, events one row per event,
-- customers one row per customer.
--
-- Type habits: ids BIGINT; money DECIMAL(12, 2), never DOUBLE;
-- ds VARCHAR 'YYYY-MM-DD' (ISO strings sort/compare as text),
-- event times TIMESTAMP. VARCHAR takes no length in Presto/Trino.

-- Read a table's anatomy before analyzing it.
DESCRIBE orders;

DESCRIBE customers;

-- The grain check: rows vs distinct keys must match.
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS n_unique_orders
FROM orders;

SELECT COUNT(*) AS n_rows, COUNT(DISTINCT customer_id) AS n_unique_customers
FROM customers;

-- Why money is DECIMAL: exact digits vs binary floating point.
SELECT
    DECIMAL '0.1' + DECIMAL '0.2' AS decimal_sum,              -- 0.3
    CAST(0.1 AS DOUBLE) + CAST(0.2 AS DOUBLE) AS double_sum;   -- 0.30000000000000004

-- ds compares correctly as plain text; literals stay strings.
SELECT order_id, ds
FROM orders
WHERE ds >= '2026-09-14' AND ds < '2026-09-16'
ORDER BY order_id;

-- Date/timestamp literals carry their type in the literal.
SELECT DATE '2026-09-15' AS d, TIMESTAMP '2026-09-15 10:00:00' AS ts;
