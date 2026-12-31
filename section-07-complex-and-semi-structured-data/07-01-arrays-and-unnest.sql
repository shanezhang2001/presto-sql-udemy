-- Section 7 · Lecture 7.1 — Arrays and UNNEST (with the NULL-array guard)
-- Adapted from the book §9 "Arrays, maps, and rows" and the §0 recap.

-- ── Array basics: indexes are one-based; ELEMENT_AT returns NULL
--    instead of failing when an index is out of range.
SELECT
    CARDINALITY(ARRAY[1, 2, 2, 3]) AS element_count,
    ARRAY_DISTINCT(ARRAY[1, 2, 2, 3]) AS distinct_values,
    ELEMENT_AT(ARRAY['a', 'b', 'c'], -1) AS last_value,
    SLICE(ARRAY['a', 'b', 'c', 'd'], 2, 2) AS middle_values,
    CONTAINS(ARRAY['web', 'app'], 'app') AS contains_app;
;

-- ── Lambda functions: filter, transform, match, reduce.
--    REDUCE has four parts: input array, initial state, per-element
--    update, and final-state conversion.
SELECT
    FILTER(ARRAY[5, -6, NULL, 7], x -> x > 0) AS positive_values,
    TRANSFORM(ARRAY[1, 2, 3], x -> x * x) AS squared_values,
    ANY_MATCH(ARRAY[1, 4, 7], x -> x > 5) AS has_large_value,
    REDUCE(
        ARRAY[1, 2, 3],
        0,
        (total, value) -> total + value,
        total -> total
    ) AS value_sum;
;

-- ── UNNEST one array: grain changes from one row per entity
--    to one row per array element.
WITH sample(entity_id, values_array) AS (
    VALUES (1, ARRAY[10, 20, 30])
)
SELECT entity_id, value
FROM sample
CROSS JOIN UNNEST(values_array) AS u(value);
;

-- ── The NULL/empty trap: a cross join emits no row for a null or
--    empty array, so users 2 and 3 vanish from the output.
WITH events(user_id, tags) AS (
    VALUES
        (1, ARRAY['a', 'b']),
        (2, CAST(ARRAY[] AS ARRAY<VARCHAR>)),
        (3, CAST(NULL AS ARRAY<VARCHAR>))
)
SELECT user_id, tag
FROM events
CROSS JOIN UNNEST(tags) AS u(tag)
ORDER BY 1, 2;
;

-- ── VERIFIED guard: coalesce to a one-element NULL array so the
--    NULL-array row survives with a NULL element. The empty array
--    still contributes zero rows (an empty array has nothing to
--    unnest — coalescing to ARRAY[] alone does not bring the row back).
WITH events(user_id, tags) AS (
    VALUES
        (1, ARRAY['a', 'b']),
        (2, CAST(ARRAY[] AS ARRAY<VARCHAR>)),
        (3, CAST(NULL AS ARRAY<VARCHAR>))
)
SELECT user_id, tag
FROM events
CROSS JOIN UNNEST(COALESCE(tags, ARRAY[CAST(NULL AS VARCHAR)])) AS u(tag)
ORDER BY 1, 2;
;

-- ── Alternative that keeps EVERY row: LEFT JOIN UNNEST ... ON TRUE
--    is Trino-only syntax (PrestoDB rejects it). The portable form
--    that runs on both engines is the CROSS JOIN UNNEST guard:
--    coalesce NULL/empty to a one-element NULL array.
SELECT e.entity_id, u.value
FROM events e
CROSS JOIN UNNEST(
    CASE
        WHEN e.values_array IS NULL OR CARDINALITY(e.values_array) = 0
        THEN ARRAY[CAST(NULL AS DOUBLE)]
        ELSE e.values_array
    END
) AS u(value)
ORDER BY 1, 2;
;

-- ── Measure before you explode; keep exploded cardinality below
--    1000 per row. Cap with SLICE before UNNEST.
WITH big_tags AS (
    SELECT ARRAY_AGG(CAST(x AS VARCHAR)) AS tags
    FROM UNNEST(SEQUENCE(1, 5000)) AS t(x)
),
events(event_id, tags) AS (
    SELECT 1, ARRAY['a', 'b', 'c']
    UNION ALL
    SELECT 2, tags FROM big_tags
)
SELECT event_id, CARDINALITY(tags) AS n_tags
FROM events
WHERE CARDINALITY(tags) >= 1000;
;

-- ── Capped explosion for a large array.
WITH big_tags AS (
    SELECT ARRAY_AGG(CAST(x AS VARCHAR)) AS tags
    FROM UNNEST(SEQUENCE(1, 5000)) AS t(x)
),
events(event_id, tags) AS (
    SELECT 1, ARRAY['a', 'b', 'c']
    UNION ALL
    SELECT 2, tags FROM big_tags
)
SELECT COUNT(*) AS rows_after_cap
FROM events
CROSS JOIN UNNEST(SLICE(tags, 1, 1000)) AS t(tag)
WHERE event_id = 2;
;
