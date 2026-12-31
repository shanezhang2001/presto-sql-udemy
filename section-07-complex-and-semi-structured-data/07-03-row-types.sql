-- Section 7 · Lecture 7.3 — ROW types
-- Adapted from the book §9 "Arrays, maps, and rows".

-- ── Typed rows: CAST gives the row stable field names and types.
WITH sample AS (
    SELECT CAST(
        ROW('web', 42)
        AS ROW(channel VARCHAR, event_count BIGINT)
    ) AS metric
)
SELECT metric.channel, metric.event_count
FROM sample;
;

-- ── Structs group related columns into one value: one column
--    instead of three, passed and compared as a unit.
WITH users AS (
    SELECT CAST(
        ROW('221 B Baker St', 'London', 'NW1 6XE')
        AS ROW(street VARCHAR, city VARCHAR, zip VARCHAR)
    ) AS address
)
SELECT address.city
FROM users;
;

-- ── Member order is positional: the first value binds to the first
--    declared member, regardless of names. This succeeds ...
WITH p AS (
    SELECT CAST(ROW('Alice', 30) AS ROW(name VARCHAR, age INT)) AS person
)
SELECT person.name, person.age FROM p;
;

-- ── ... but swapping the two values fails trying to cast 'Alice'
--    to INT (or silently coerces when types happen to be compatible).
--    Intentional failure, kept as a comment so the file runs end to end:
-- WITH p AS (
--     SELECT CAST(ROW(30, 'Alice') AS ROW(name VARCHAR, age INT)) AS person
-- )
-- SELECT person.name, person.age FROM p;
;

-- ── The classic line-items pattern: arrays of structs, exploded by
--    UNNEST with positional column aliases.
WITH orders AS (
    SELECT CAST(
        ARRAY[ROW('apple', 2, 1.50), ROW('bread', 1, 3.00)]
        AS ARRAY<ROW(item VARCHAR, qty INT, price DOUBLE)>
    ) AS items
)
SELECT item, qty, price
FROM orders
CROSS JOIN UNNEST(items) AS t(item, qty, price);
;

-- ── Analyze an array of rows without exploding it: prefer lambdas
--    when the result remains at the parent grain.
SELECT
    entity_id,
    -- ARRAY_SUM is PrestoDB-only (Trino lacks it); REDUCE is portable.
    REDUCE(
        TRANSFORM(items, item -> CAST(COALESCE(item.amount, 0) AS DOUBLE)),
        0.0, (s, x) -> s + x, s -> s
    ) AS total_item_amount,
    ANY_MATCH(items, item -> item.status = 'completed')
        AS has_completed_item
FROM events;
;
