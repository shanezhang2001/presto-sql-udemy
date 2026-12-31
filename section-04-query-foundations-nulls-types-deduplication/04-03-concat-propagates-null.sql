-- Section 4, Lecture 4.3 — CONCAT propagates NULL
-- Adapted from §4 and the §0 count-variant pattern in the book.
-- The book's verified claim: CONCAT returns NULL when any input is NULL.
-- It does NOT skip NULLs — it behaves like ||, not like an aggregator.

-- 1. The basic case, straight from the book's string-functions recap.
SELECT CONCAT('a', '-', 'b') AS joined;              -- 'a-b'

-- 2. One NULL poisons the whole result.
WITH t(a, b) AS (
    VALUES ('x', 1), ('x', 1), ('y', 2), (NULL, 3)
)
SELECT
    a,
    b,
    CONCAT(a, '-', CAST(b AS VARCHAR)) AS pair
FROM t;
-- pair: 'x-1', 'x-1', 'y-2', NULL
-- The NULL row contributes no pair — CONCAT returned NULL for that row.

-- 3. The consequence: COUNT(DISTINCT CONCAT(...)) silently drops NULL rows.
WITH t(a, b) AS (
    VALUES ('x', 1), ('x', 1), ('y', 2), (NULL, 3)
)
SELECT COUNT(DISTINCT CONCAT(a, '-', CAST(b AS VARCHAR))) AS n_unique_pairs
FROM t;
-- Result: 2. The (NULL, 3) pair is invisible to the count.
-- If NULLs are real data, this metric undercounts. Decide deliberately.

-- 4. Workaround A: COALESCE the nullable input first — the book's NULL guard.
WITH t(a, b) AS (
    VALUES ('x', 1), ('x', 1), ('y', 2), (NULL, 3)
)
SELECT
    a,
    b,
    CONCAT(COALESCE(a, 'unknown'), '-', CAST(b AS VARCHAR)) AS pair_guarded
FROM t;
-- pair_guarded: 'x-1', 'x-1', 'y-2', 'unknown-3'
-- Pick a fill value that cannot collide with real data.

-- 5. Workaround B: skip NULL arguments instead of poisoning the result.
-- Trino form: CONCAT_WS('-', 'a', NULL, 'b') -> 'a-b' (PrestoDB 0.300
-- has no CONCAT_WS). Portable equivalent on both engines:
SELECT ARRAY_JOIN(
    FILTER(ARRAY['a', CAST(NULL AS VARCHAR), 'b'], x -> x IS NOT NULL),
    '-'
) AS ws;                                              -- 'a-b'
SELECT ARRAY_JOIN(
    FILTER(ARRAY[CAST(NULL AS VARCHAR), CAST(NULL AS VARCHAR)], x -> x IS NOT NULL),
    '-'
) AS ws_all_null;                                     -- '' (empty string)

-- 6. Related guard, verified in the book: string functions return NULL on NULL input.
-- LOWER(TRIM(NULL)) returns NULL — it does not throw.
SELECT
    LOWER(TRIM(NULL)) AS chained_null,     -- NULL
    TRIM(COALESCE(NULL, '')) AS guarded;   -- '' : COALESCE first when you need a value
