-- Section 7 · Lecture 7.5 — Dates and strings
-- Adapted from the book §11 "Dates, strings, JSON, bitmasks, and
-- pseudonymization".

-- ── Date and timestamp operations. In Presto format strings, %m is
--    month and %i is minute. Use an explicit time zone rather than
--    adding a fixed number of hours; daylight-saving transitions make
--    fixed offsets unsafe.
WITH sample AS (
    SELECT
        1789478400 AS created_epoch_seconds,
        '2026-09-15' AS date_text,
        TIMESTAMP '2026-09-15 10:30:00' AS event_ts,
        DATE '2026-09-01' AS start_date,
        DATE '2026-09-15' AS end_date
)
SELECT
    FROM_UNIXTIME(created_epoch_seconds) AS created_ts,
    DATE(DATE_PARSE(date_text, '%Y-%m-%d')) AS parsed_date,
    DATE_FORMAT(event_ts, '%Y-%m-%d %H:%i:%s') AS display_time,
    DATE_DIFF('day', start_date, end_date) AS elapsed_days,
    DATE_TRUNC('quarter', event_ts) AS quarter_start
FROM sample;
;

-- ── Parse YYYY-MM-DD text to a DATE; days elapsed since 2026-09-01.
SELECT
    DATE(DATE_PARSE('2026-09-15', '%Y-%m-%d')) AS parsed_date,
    DATE_DIFF('day', DATE '2026-09-01', DATE '2026-09-15') AS elapsed_days;
;

-- ── String parsing: SPLIT + ELEMENT_AT(-1) for the last token,
--    SPLIT_PART for a direct token, REGEXP_EXTRACT / REGEXP_EXTRACT_ALL.
SELECT
    ELEMENT_AT(SPLIT('a,b,c', ','), -1) AS last_token,
    SPLIT_PART('10.20.30.40', '.', 1) AS first_token,
    REGEXP_EXTRACT('error at https://example/path', 'https://[^\s]+')
        AS extracted_url,
    REGEXP_EXTRACT_ALL('1d 2h 14m', '\d+') AS numeric_tokens;
;

-- ── Last dash-separated token of a region string; every numeric
--    token out of a free-text message.
SELECT
    ELEMENT_AT(SPLIT('us-west-2', '-'), -1) AS region_suffix,
    REGEXP_EXTRACT_ALL('order 42 ships in 3 days', '\d+') AS numbers;
;

-- ── LIKE: % matches zero or more characters, _ matches one. Escape
--    a literal underscore: column_name LIKE '%\_id' ESCAPE '\'.
-- LIKE works on VARCHAR: cast ids before pattern-matching them.
SELECT CAST(order_id AS VARCHAR) AS order_id_text
FROM orders
WHERE CAST(order_id AS VARCHAR) LIKE '%\_id' ESCAPE '\';
;
