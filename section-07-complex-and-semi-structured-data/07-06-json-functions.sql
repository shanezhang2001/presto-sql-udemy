-- Section 7 · Lecture 7.6 — JSON functions
-- Adapted from the book §11 "Dates, strings, JSON, bitmasks, and
-- pseudonymization".

-- ── Parse JSON into typed structures: prefer typed casts when the
--    schema is known; use TRY_CAST at untrusted boundaries and
--    measure parse failures.
WITH sample AS (
    SELECT JSON_PARSE(
        '[{"name":"a","value":1},{"name":"b","value":2}]'
    ) AS payload
)
SELECT CAST(
    payload AS ARRAY(ROW(name VARCHAR, value BIGINT))
) AS typed_items
FROM sample;
;

-- ── Extract fields from raw JSON text: JSON_EXTRACT_SCALAR pulls one
--    field by path without parsing the whole document. A missing path
--    returns NULL rather than failing; the result is always VARCHAR,
--    so cast it to the type you need. Per-field extraction is cheaper
--    when you need one or two fields.
WITH events AS (
    SELECT '{"user":{"id": 101, "plan": "pro"}, "amount": 49.99}' AS raw_json
)
SELECT
    JSON_EXTRACT_SCALAR(raw_json, '$.user.id') AS user_id,
    JSON_EXTRACT_SCALAR(raw_json, '$.user.plan') AS plan,
    JSON_EXTRACT_SCALAR(raw_json, '$.missing') AS missing,
    CAST(JSON_EXTRACT_SCALAR(raw_json, '$.user.id') AS BIGINT) AS user_id_bigint
FROM events;
;

-- ── Validate numeric text: TRY_CAST handles malformed text; IS_FINITE
--    rejects valid IEEE values such as NaN and infinity.
SELECT
    raw_value,
    COALESCE(
        IS_FINITE(TRY_CAST(raw_value AS DOUBLE)),
        FALSE
    ) AS is_valid_number
FROM staging;
;

-- ── Check an empty JSON object.
SELECT
    "json_value",
    CARDINALITY(CAST("json_value" AS MAP(VARCHAR, JSON))) = 0 AS is_empty_object
FROM staging;
;
