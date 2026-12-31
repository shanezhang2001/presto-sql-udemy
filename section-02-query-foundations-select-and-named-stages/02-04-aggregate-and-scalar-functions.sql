-- Section 2, Lecture 2.4 — Functions batch: aggregates and scalars
-- Adapted from the book's Front-matter queries.

-- ── Demo 1: aggregates collapse rows; NULLs are ignored except by COUNT(*)
WITH scores(user_id, score) AS (
    VALUES (1, 80), (2, NULL), (3, 90)
)
SELECT
    COUNT(*) AS n_rows,              -- counts rows, NULLs included
    COUNT(score) AS n_scores,        -- counts non-NULL values only
    COUNT(DISTINCT score) AS n_unique,
    SUM(score) AS total,
    AVG(score) AS avg_score,         -- ignores the NULL
    MIN(score) AS min_score,
    MAX(score) AS max_score
FROM scores;
-- Expected: 3 | 2 | 2 | 170 | 85.0 | 80 | 90

-- ── Demo 2: scalars work row by row
WITH scores(user_id, score, bonus) AS (
    VALUES (1, 80, 5), (2, NULL, 10), (3, 90, NULL)
)
SELECT
    user_id,
    COALESCE(score, 0) AS score_filled,      -- first non-NULL wins
    NULLIF(score, 0) AS score_no_zero,       -- NULL when score = 0
    GREATEST(score, 70) AS floor_70,         -- NULL if any argument is NULL
    LEAST(COALESCE(bonus, 0), 8) AS bonus_capped,
    IF(score IS NULL, 'missing', 'present') AS score_status,
    CASE
        WHEN score >= 90 THEN 'A'
        WHEN score >= 80 THEN 'B'
        ELSE 'C'
    END AS grade
FROM scores
ORDER BY 1;
-- Never test nullity with = : WHERE score = NULL matches nothing.
-- Always use score IS NULL (or IS NOT NULL).

-- ── Demo 3: basic string functions
SELECT
    LOWER('North') AS lower_name,            -- 'north'
    UPPER('web') AS upper_channel,           -- 'WEB'
    LENGTH('hello') AS len,                  -- 5
    TRIM('  padded  ') AS trimmed,           -- 'padded'
    SUBSTR('2026-09-15', 1, 7) AS ym,        -- '2026-09'
    REPLACE('a-b-c', '-', '/') AS slashed,   -- 'a/b/c'
    CONCAT('a', '-', 'b') AS joined;         -- 'a-b'
-- CONCAT propagates NULL: any NULL input makes the whole result NULL.

-- ── Demo 4: basic date functions (DAY_OF_WEEK is ISO: Monday = 1)
SELECT
    DATE '2026-09-15' AS d,
    DATE_ADD('day', 7, DATE '2026-09-15') AS plus_7_days,
    DATE_DIFF('day', DATE '2026-09-01', DATE '2026-09-15') AS days_between,
    DATE_TRUNC('month', TIMESTAMP '2026-09-15 10:30:00') AS month_start,
    YEAR(DATE '2026-09-15') AS yr,
    MONTH(DATE '2026-09-15') AS mo,
    DAY_OF_WEEK(DATE '2026-09-15') AS dow;

-- ── Demo 5: CAST fails loudly on bad values; TRY_CAST returns NULL instead
SELECT
    CAST('42' AS INTEGER) AS str_to_int,        -- 42
    CAST(42 AS VARCHAR) AS int_to_str,          -- '42'
    CAST('2026-09-15' AS DATE) AS str_to_date,  -- 2026-09-15
    TRY_CAST('abc' AS INTEGER) AS safe_cast;    -- NULL, no error
