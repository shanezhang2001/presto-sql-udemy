-- Lecture 5.4 — Gaps and islands
-- Adapted from "Presto SQL for Business Analytics", §6
-- "Gaps and islands: contiguous ranges with the row_number trick".
-- Uses the book's SANITIZED dates (01-06/01-07/01-09) with no state overlap.

WITH periods(period_state, period_date) AS (
    VALUES
        ('succeeded', DATE '2019-01-01'),
        ('succeeded', DATE '2019-01-02'),
        ('succeeded', DATE '2019-01-04'),
        ('failed',    DATE '2019-01-06'),
        ('failed',    DATE '2019-01-07'),
        ('failed',    DATE '2019-01-09')
),
numbered AS (
    SELECT
        period_state,
        period_date,
        DATE_DIFF('day', DATE '2019-01-01', period_date)
            - ROW_NUMBER() OVER (
                PARTITION BY period_state
                ORDER BY period_date
              ) AS island_id
    FROM periods
)
SELECT
    period_state,
    MIN(period_date) AS start_date,
    MAX(period_date) AS end_date,
    COUNT(*) AS day_count
FROM numbered
GROUP BY 1, island_id
ORDER BY 2;

-- How the trick works:
--   island_id = day_offset - row_number
-- succeeded: offsets 0,1,3 minus row numbers 1,2,3 -> island ids -1, -1, 0
-- failed:    offsets 5,6,8 minus row numbers 1,2,3 -> island ids  4,  4, 5
-- Consecutive values grow at the same rate as the row number, so the
-- difference is constant within an island and changes at every gap.
