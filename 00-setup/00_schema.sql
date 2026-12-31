-- Presto & Trino SQL for Business Analytics (Udemy) — sample schema
-- Run the four 00-setup files in order, then any lecture .sql.
-- Idempotent: safe to re-run (tables are dropped and recreated).
--
-- Conventions (from the course):
--   * Identifiers are BIGINT — ids and counts outgrow INTEGER.
--   * Money is DECIMAL(12, 2), never DOUBLE (DOUBLE is approximate).
--   * ds is VARCHAR holding ISO 'YYYY-MM-DD' strings, so partition
--     predicates stay plain string literals with no casts.
--   * VARCHAR takes no length in Presto/Trino.
--
-- Production (Hive connector) form of orders adds a partition clause:
--   CREATE TABLE orders (...) WITH (partitioned_by = ARRAY['ds']);
-- The memory catalog used in this repo does not support
-- partitioned_by, so the runnable form below drops the WITH clause;
-- the schema is unchanged.
--
-- Note on customers: the course introduces it with three columns
-- (customer_id, name, segment — lecture 1.5). Later lectures also
-- read region / status / update_ts / ds from it, so the setup
-- version carries those extra columns. The 12 orders / 6 customers
-- and every smoke-test number are exactly as in the course.

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id    BIGINT,
    customer_id BIGINT,
    amount      DECIMAL(12, 2),
    ds          VARCHAR,   -- partition key, 'YYYY-MM-DD' string
    region      VARCHAR,
    channel     VARCHAR,
    status      VARCHAR,
    order_ts    TIMESTAMP
);

DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id BIGINT,
    name        VARCHAR,
    segment     VARCHAR,
    region      VARCHAR,
    status      VARCHAR,
    update_ts   TIMESTAMP,
    ds          VARCHAR    -- partition key, 'YYYY-MM-DD' string
);

-- events: one row per event. The complex-typed columns back
-- Section 7 (arrays / maps / rows) and lecture 8.7 (subfield
-- pushdown over events.orders).
DROP TABLE IF EXISTS events;
CREATE TABLE events (
    entity_id           BIGINT,
    event_ts            TIMESTAMP,
    event_type          VARCHAR,
    values_array        ARRAY<DOUBLE>,
    items               ARRAY<ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR)>,
    attributes_map      MAP<VARCHAR, VARCHAR>,
    status              VARCHAR,
    category            VARCHAR,
    client              VARCHAR,
    orders              ARRAY<ROW(is_on_sale BOOLEAN, unit_price DOUBLE)>,
    raw_feature_map     MAP<VARCHAR, VARCHAR>,
    allowed_keys        ARRAY<VARCHAR>,
    selected_feature_map MAP<VARCHAR, DOUBLE>,
    status_by_code      MAP<BIGINT, VARCHAR>,
    candidates          ARRAY<ROW(priority INTEGER, selected_value VARCHAR)>,
    items_by_group      MAP<VARCHAR, ARRAY<ROW(item_id BIGINT, score DOUBLE)>>,
    ds                  VARCHAR
);
