-- ============================================================
-- Presto & Trino SQL for Business Analytics — Section 1
-- Lecture 1.5: The neutral sample schema
-- ============================================================
-- Every example in the course runs against these two tables.
-- Grain: orders = one row per order; customers = one row per customer.
--
-- Conventions (from the book):
--   * Identifiers are BIGINT — ids and counts outgrow INTEGER.
--   * Money is DECIMAL(12, 2), never DOUBLE (DOUBLE is approximate).
--   * ds is VARCHAR holding ISO 'YYYY-MM-DD' strings, so partition
--     predicates stay plain string literals with no casts.
--   * VARCHAR takes no length in Presto/Trino.
-- ============================================================

-- Production (Hive connector) form adds a partition clause:
--   CREATE TABLE orders (...) WITH (partitioned_by = ARRAY['ds']);
-- The memory catalog in this repo does not support partitioned_by,
-- so the runnable form below drops the WITH clause; schema unchanged.
-- DROP ... IF EXISTS makes the file safe to re-run. Note: this
-- lecture recreates the core 3-column customers; re-run 00-setup
-- afterwards to restore the wider setup version later lectures use.
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id    BIGINT,
    customer_id BIGINT,
    amount      DECIMAL(12, 2),
    ds          VARCHAR,
    region      VARCHAR,
    channel     VARCHAR,
    status      VARCHAR,
    order_ts    TIMESTAMP
);

DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id BIGINT,
    name        VARCHAR,
    segment     VARCHAR
);

-- 12 orders across three days. NULLs are deliberate: production data
-- has them, and the course teaches you to handle them.
INSERT INTO orders VALUES
    (1,  101,  10.00, '2026-09-13', 'north', 'web',   'completed', TIMESTAMP '2026-09-13 08:12:00'),
    (2,  102,  20.00, '2026-09-13', 'north', 'store', 'completed', TIMESTAMP '2026-09-13 11:45:00'),
    (3,  103,  30.00, '2026-09-13', 'south', 'web',   'pending',   TIMESTAMP '2026-09-13 14:03:00'),
    (4,  101,  40.00, '2026-09-14', 'north', 'web',   'completed', TIMESTAMP '2026-09-14 09:27:00'),
    (5,  104,  25.00, '2026-09-14', 'south', 'store', 'completed', TIMESTAMP '2026-09-14 12:50:00'),
    (6,  102,  55.00, '2026-09-14', 'north', 'web',   'completed', TIMESTAMP '2026-09-14 16:19:00'),
    (7,  105,  70.00, '2026-09-14', NULL,    'web',   'pending',   TIMESTAMP '2026-09-14 18:02:00'),
    (8,  101,  15.00, '2026-09-15', 'north', 'store', 'completed', TIMESTAMP '2026-09-15 10:11:00'),
    (9,  103,  90.00, '2026-09-15', 'south', 'web',   'completed', TIMESTAMP '2026-09-15 13:36:00'),
    (10, 104, 120.00, '2026-09-15', 'south', 'store', 'completed', TIMESTAMP '2026-09-15 15:58:00'),
    (11, 102,  35.00, '2026-09-15', 'north', 'web',   'pending',   TIMESTAMP '2026-09-15 17:24:00'),
    (12, 106,  48.00, '2026-09-15', 'east',  'web',   'completed', TIMESTAMP '2026-09-15 19:47:00');

-- 6 customers, one row per customer. Eli and Fay have no segment (NULL),
-- so GROUP BY segment exercises NULL-group behavior on purpose.
INSERT INTO customers VALUES
    (101, 'Ann', 'gold'),
    (102, 'Bo',  'silver'),
    (103, 'Cy',  'gold'),
    (104, 'De',  'silver'),
    (105, 'Eli', NULL),
    (106, 'Fay', NULL);
