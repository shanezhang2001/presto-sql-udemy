-- Section 4, Lecture 4.2 — Type semantics: CAST vs TRY_CAST
-- Adapted from §4 of the book: "NULL and type semantics".

-- 1. Presto does not implicitly cast between VARCHAR and numbers.
-- WHERE customer_id = '101' on an INTEGER column fails instead of guessing.
-- Cast explicitly:
-- WHERE customer_id = CAST('101' AS INTEGER)

-- 2. Integer division is the classic silent trap: 5 / 2 is 2.
SELECT
    5 / 2 AS integer_division,                 -- 2: both operands are integers
    CAST(5 AS DOUBLE) / 2 AS double_division;  -- 2.5
-- Get a fractional result with an explicit cast.

-- 3. A CAST that cannot convert aborts the whole query.
-- Run to see the failure, then comment it out:
-- SELECT CAST('not-a-number' AS INTEGER);     -- fails the query
-- CAST works when the value's shape is valid:
SELECT CAST('2026-09-15' AS DATE) AS ok_date;  -- 2026-09-15

-- 4. TRY_CAST: the safe path at untrusted boundaries. Returns NULL instead of failing.
SELECT
    TRY_CAST('99999999999999999999999' AS BIGINT) AS safe_value;  -- NULL, no failure

SELECT
    TRY_CAST('2026-09-15' AS DATE) AS good_date,     -- 2026-09-15
    TRY_CAST('not-a-date' AS DATE) AS bad_date;       -- NULL

-- 5. BIGINT arithmetic throws on overflow instead of wrapping silently.
-- Run to see the failure, then comment it out:
-- SELECT CAST(9223372036854775807 AS BIGINT) + 1;    -- fails the query
-- When values can approach 9.2 x 10^18, widen to DECIMAL before aggregating:
SELECT
    CAST(9223372036854775807 AS DECIMAL(20, 0)) + 1 AS widened;  -- 9223372036854775808

-- 6. DECIMAL is exact base-10 arithmetic; DOUBLE is binary floating point.
SELECT
    DECIMAL '0.1' + DECIMAL '0.2' AS decimal_sum,              -- 0.3
    CAST(0.1 AS DOUBLE) + CAST(0.2 AS DOUBLE) AS double_sum;   -- 0.30000000000000004
-- Rule: DECIMAL for money and anything compared for equality.
--       DOUBLE for measurements and approximate statistics.
