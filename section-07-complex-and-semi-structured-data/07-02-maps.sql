-- Section 7 · Lecture 7.2 — Maps
-- Adapted from the book §9 "Arrays, maps, and rows".

-- ── Map basics: MAP zips parallel key/value arrays. ELEMENT_AT is a
--    key lookup on maps (NULL for a missing key).
WITH sample AS (
    SELECT MAP(
        ARRAY['web', 'app'],
        ARRAY[100, 80]
    ) AS count_by_channel
)
SELECT
    ELEMENT_AT(count_by_channel, 'web') AS web_count,
    MAP_KEYS(count_by_channel) AS channels,
    MAP_VALUES(count_by_channel) AS counts
FROM sample;
;

-- ── Build maps with MAP_AGG. Keys must be unique within each group;
--    if keys repeat, aggregate first or use multimap_agg.
SELECT
    region,
    MAP_AGG(channel, order_count) AS order_count_by_channel
FROM regional_channel_counts
GROUP BY 1;
;

-- ── Unnest a map: one row per entry, key and value as two columns.
SELECT metric_name, metric_value
FROM metric_rows
CROSS JOIN UNNEST(metric_map) AS u(metric_name, metric_value);
;

-- ── Cardinality guard applies to maps too: SLICE the key array
--    below 1000 before unnesting the keys.
SELECT
    metric_name,
    ELEMENT_AT(metric_map, metric_name) AS metric_value
FROM metric_rows
CROSS JOIN UNNEST(SLICE(MAP_KEYS(metric_map), 1, 1000)) AS u(metric_name);
;

-- ── Align related maps by key, never by iteration order.
WITH channels AS (
    SELECT
        MAP(ARRAY['web', 'app'], ARRAY[100, 80]) AS count_by_channel,
        MAP(ARRAY['web', 'app'], ARRAY[4999.00, 3200.00]) AS revenue_by_channel
)
SELECT
    ELEMENT_AT(count_by_channel, 'web') AS web_count,
    ELEMENT_AT(revenue_by_channel, 'web') AS web_revenue
FROM channels;
;
