-- Section 8.6 — Byte-parity validation with CHECKSUM(ROW(...))
-- Adapted from §14 "Byte-parity comparison with CHECKSUM(ROW(...))"
-- ROW(...) packages fields in a defined order; use the same columns and types
-- on both sides. Filter both sides to the same partition slice.

-- 1. Byte-parity comparison: one word, IDENTICAL or DIFFERENT.
WITH checksums AS (
    SELECT
        'test' AS source,
        COUNT(*) AS row_count,
        CHECKSUM(
            ROW(
                record_id,
                category,
                status,
                metric_value
            )
        ) AS checksum_value
    FROM test_output
    WHERE ds = '2026-09-15'

    UNION ALL

    SELECT
        'production' AS source,
        COUNT(*) AS row_count,
        CHECKSUM(
            ROW(
                record_id,
                category,
                status,
                metric_value
            )
        ) AS checksum_value
    FROM production_output
    WHERE ds = '2026-09-15'
)
SELECT
    MAX(CASE WHEN source = 'test' THEN row_count END)
        AS test_row_count,
    MAX(CASE WHEN source = 'production' THEN row_count END)
        AS production_row_count,
    MAX(CASE WHEN source = 'test' THEN checksum_value END)
        AS test_checksum,
    MAX(CASE WHEN source = 'production' THEN checksum_value END)
        AS production_checksum,
    IF(
        COUNT(DISTINCT row_count) = 1
        AND COUNT(DISTINCT checksum_value) = 1,
        'IDENTICAL',
        'DIFFERENT'
    ) AS comparison_result
FROM checksums;

-- 2. Step 1 after a DIFFERENT: find the differing rows with EXCEPT.
SELECT record_id, region, category, status, metric_value
FROM test_output
WHERE ds = '2026-09-15'
EXCEPT
SELECT record_id, region, category, status, metric_value
FROM production_output
WHERE ds = '2026-09-15';

-- 3. Step 2: join differing keys back and count per-column mismatches.
-- IS DISTINCT FROM treats two nulls as equal, so null-vs-null is not a mismatch.
WITH diff_keys AS (
    SELECT record_id
    FROM (
        SELECT record_id, region, category, status, metric_value
        FROM test_output
        WHERE ds = '2026-09-15'
        EXCEPT
        SELECT record_id, region, category, status, metric_value
        FROM production_output
        WHERE ds = '2026-09-15'
    )
),
paired AS (
    SELECT
        t.region AS test_region,
        p.region AS production_region,
        t.category AS test_category,
        p.category AS production_category,
        t.status AS test_status,
        p.status AS production_status,
        t.metric_value AS test_metric,
        p.metric_value AS production_metric
    FROM diff_keys k
    JOIN test_output t
        ON t.record_id = k.record_id
        AND t.ds = '2026-09-15'
    JOIN production_output p
        ON p.record_id = k.record_id
        AND p.ds = '2026-09-15'
)
SELECT
    COUNT_IF(test_region IS DISTINCT FROM production_region)
        AS region_mismatches,
    COUNT_IF(test_category IS DISTINCT FROM production_category)
        AS category_mismatches,
    COUNT_IF(test_status IS DISTINCT FROM production_status)
        AS status_mismatches,
    COUNT_IF(test_metric IS DISTINCT FROM production_metric)
        AS metric_mismatches
FROM paired;

-- 4. Uniqueness check: an empty result is the passing state.
SELECT order_id, COUNT(*) AS row_count
FROM orders
WHERE ds = '2026-09-15'
GROUP BY 1
HAVING COUNT(*) > 1
ORDER BY row_count DESC;

-- 5. Reconciliation funnel: the stage where counts diverge is the stage with the bug.
SELECT
    'raw' AS stage, COUNT(*) AS row_count
FROM staging_orders WHERE ds = '2026-09-15'
UNION ALL
SELECT 'deduped', COUNT(*) FROM orders WHERE ds = '2026-09-15'
UNION ALL
SELECT 'joined', COUNT(*) FROM orders_enriched WHERE ds = '2026-09-15';

-- 6. Null-rate comparison between test and production.
SELECT
    'test' AS source,
    1.0 * COUNT_IF(amount IS NULL) / COUNT(*) AS amount_null_rate,
    1.0 * COUNT_IF(customer_id IS NULL) / COUNT(*) AS customer_null_rate
FROM test_output
WHERE ds = '2026-09-15'
UNION ALL
SELECT
    'production',
    1.0 * COUNT_IF(amount IS NULL) / COUNT(*),
    1.0 * COUNT_IF(customer_id IS NULL) / COUNT(*)
FROM production_output
WHERE ds = '2026-09-15';
