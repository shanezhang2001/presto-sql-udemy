-- Section 7 · Lecture 7.4 — Advanced complex-type patterns
-- Adapted from the book §10 "Advanced complex-type patterns".

-- ── Filter before UNNEST: pruning the map first reduces row fan-out
--    and memory pressure.
SELECT metric_key, metric_value
FROM event_metrics
CROSS JOIN UNNEST(
    MAP_FILTER(
        metric_map,
        (key, value) -> CONTAINS(required_keys, key)
            AND value IS NOT NULL
    )
) AS u(metric_key, metric_value);
;

-- ── Probe a small key allowlist without exploding a large map: unnest
--    the three constants, look each up with ELEMENT_AT. Use a separate
--    presence check when a missing key and a present key with a null
--    value have different meanings.
SELECT
    requested_key,
    ELEMENT_AT(metric_map, requested_key) AS metric_value
FROM event_metrics
CROSS JOIN UNNEST(ARRAY[101, 205, 309]) AS u(requested_key)
WHERE CONTAINS(MAP_KEYS(metric_map), requested_key);
;

-- ── Build sparse feature maps: trim keys to the allowlist, cast each
--    value to DOUBLE, rebuild with MAP_FROM_ENTRIES (keys must be
--    non-null and unique; use an explicitly typed empty map for
--    branches with no features).
SELECT
    MAP_FROM_ENTRIES(
        TRANSFORM(
            FILTER(MAP_KEYS(raw_feature_map), key -> CONTAINS(allowed_keys, key)),
            key -> ROW(
                key,
                CAST(ELEMENT_AT(raw_feature_map, key) AS DOUBLE)
            )
        )
    ) AS selected_feature_map
FROM events;
;

-- ── Aggregate the sparse feature maps: union the per-row maps and
--    sum values by key. PrestoDB form: MAP_UNION_SUM(selected_feature_map)
--    (Trino has no MAP_UNION_SUM). Portable equivalent on both:
WITH exploded AS (
    SELECT feature_key, feature_value
    FROM events
    CROSS JOIN UNNEST(selected_feature_map) AS u(feature_key, feature_value)
),
summed AS (
    SELECT feature_key, SUM(feature_value) AS total_value
    FROM exploded
    GROUP BY 1
)
SELECT MAP_AGG(feature_key, total_value) AS feature_total_by_key
FROM summed;
;

-- ── Normalize keys and values without unnesting. Transformed keys
--    must remain unique: define a collision policy before normalizing
--    keys that can collapse to the same value.
SELECT
    TRANSFORM_VALUES(
        TRANSFORM_KEYS(
            status_by_code,
            (code, value) -> CAST(code AS VARCHAR)
        ),
        (code, value) -> LOWER(TRIM(value))
    ) AS normalized_status_by_code
FROM events;
;

-- ── Keep array position with WITH ORDINALITY (one-based).
SELECT
    entity_id,
    value,
    position
FROM events
CROSS JOIN UNNEST(values_array)
    WITH ORDINALITY AS u(value, position);
;

-- ── Use a typed ROW as REDUCE state: the comparison happens within
--    one array and the state contains multiple fields. Use max_by
--    for a grouped arg-max.
SELECT
    REDUCE(
        candidates,
        CAST(
            ROW(-1, CAST(NULL AS VARCHAR))
            AS ROW(priority INTEGER, selected_value VARCHAR)
        ),
        (best, candidate) ->
            IF(candidate.priority > best.priority, candidate, best),
        best -> best.selected_value
    ) AS highest_priority_value
FROM events;
;

-- ── Normalize MAP<key, ARRAY<ROW>> into ARRAY<ROW>. Sort the final
--    array explicitly if consumers require deterministic order.
SELECT
    FLATTEN(
        TRANSFORM(
            MAP_ENTRIES(items_by_group),
            entry -> TRANSFORM(
                entry[2],
                item -> CAST(
                    ROW(entry[1], item.item_id, item.score)
                    AS ROW(group_key VARCHAR, item_id BIGINT, score DOUBLE)
                )
            )
        )
    ) AS normalized_items
FROM events;
;
