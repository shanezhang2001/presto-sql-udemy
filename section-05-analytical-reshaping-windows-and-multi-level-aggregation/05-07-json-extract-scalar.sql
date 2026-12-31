-- Lecture 5.7 — JSON_EXTRACT_SCALAR for quick semi-structured reads
-- Adapted from "Presto SQL for Business Analytics", §11
-- "Extract fields from raw JSON text" (covered in Section 5 per the curriculum).
--
-- The result is always VARCHAR — cast it to the type you need.
-- A missing path returns NULL rather than failing.
-- Use JSON_PARSE plus a typed cast only when you need many fields at once;
-- per-field extraction is cheaper when you need one or two.

WITH events AS (
    SELECT '{"user":{"id": 101, "plan": "pro"}, "amount": 49.99}' AS raw_json
)
SELECT
    JSON_EXTRACT_SCALAR(raw_json, '$.user.id') AS user_id,    -- '101' as VARCHAR
    JSON_EXTRACT_SCALAR(raw_json, '$.user.plan') AS plan,     -- 'pro'
    JSON_EXTRACT_SCALAR(raw_json, '$.missing') AS missing     -- NULL, no error
FROM events;

-- Extract + cast: turn the scalar into the type the comparison needs.
WITH events AS (
    SELECT '{"user":{"id": 101, "plan": "pro"}, "amount": 49.99}' AS raw_json
)
SELECT
    CAST(JSON_EXTRACT_SCALAR(raw_json, '$.user.id') AS BIGINT) AS user_id
FROM events;

-- Extract + pivot: pull a category out of JSON, then conditionally aggregate.
WITH events(customer_id, raw_json, amount) AS (
    VALUES
        (101, '{"channel": "web"}', 10.0),
        (101, '{"channel": "app"}', 20.0),
        (102, '{"channel": "web"}', 5.0)
)
SELECT
    customer_id,
    SUM(amount) FILTER (
        WHERE JSON_EXTRACT_SCALAR(raw_json, '$.channel') = 'web'
    ) AS web_amount,
    SUM(amount) FILTER (
        WHERE JSON_EXTRACT_SCALAR(raw_json, '$.channel') = 'app'
    ) AS app_amount
FROM events
GROUP BY 1;
