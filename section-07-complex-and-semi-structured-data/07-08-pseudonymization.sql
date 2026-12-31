-- Section 7 · Lecture 7.8 — Pseudonymization
-- Adapted from the book §11 "Dates, strings, JSON, bitmasks, and
-- pseudonymization".

-- ── Deterministic pseudonymization with HMAC_SHA256. HMAC creates a
--    deterministic token for equality joins and grouping without
--    exposing the original value. It is not reversible encryption.
--    'encryptkey' below is an example key only: never hard-code a
--    production key in SQL; retrieve it through an approved
--    managed-key workflow.
SELECT
    TO_BASE64(
        HMAC_SHA256(
            CAST('abc@hotmail.com' AS VARBINARY),
            CAST('encryptkey' AS VARBINARY) -- Example key only
        )
    ) AS email_encrypted;
-- Result: /R6z+tX5vPGVWHxWL8vla7dZofigrgM4ivyKBCpRAqw=
;

-- ── Production shape: normalize values consistently before computing
--    the HMAC (case/whitespace differences hash to different tokens,
--    silently fragmenting joins), and take the key from the
--    managed-key workflow — never a string literal.
WITH normalized AS (
    SELECT LOWER(TRIM(email)) AS email_clean
    FROM users
)
SELECT
    email_clean,
    TO_BASE64(
        HMAC_SHA256(
            CAST(email_clean AS VARBINARY),
            CAST(key_from_vault AS VARBINARY) -- Managed-key workflow
        )
    ) AS email_token
FROM normalized, (SELECT CAST('managed-key' AS VARBINARY) AS key_from_vault) AS k;
;

-- ── Join and group on the token without ever exposing the original.
SELECT
    email_token,
    COUNT(*) AS order_count,
    SUM(amount) AS total_amount
FROM orders_pseudonymized
GROUP BY 1;
;
