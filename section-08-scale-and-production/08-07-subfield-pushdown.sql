-- Section 8.7 — Read only the struct fields you use (subfield pushdown)
-- Adapted from §13 "Performance engineering"
-- Mock table: events.orders is ARRAY(ROW(item_id, unit_price, quantity,
-- is_on_sale, ... about 100 more fields)). The queries below use two fields.

-- 1. BEFORE: ANY_MATCH and FILTER lambdas run over whole elements, so the
-- scan decodes every field of every element of orders.
SELECT
    client,
    COUNT_IF(ANY_MATCH(orders, c -> c.is_on_sale)) AS onsale_orders,
    SUM(CARDINALITY(FILTER(
        COALESCE(orders, ARRAY[]),
        c -> c.unit_price > 100
    ))) AS expensive_items
FROM events
WHERE ds = '2026-11-18'
GROUP BY 1;

-- 2. AFTER: project first with TRANSFORM, then test the projected values.
-- Same results on every row; the scan decodes 2 fields (is_on_sale,
-- unit_price). Requires the session property:
--   "pushdown_subfields_from_lambda_enabled": "true"
SELECT
    client,
    -- TRANSFORM, then look for TRUE: same NULL semantics as ANY_MATCH
    COUNT_IF(CONTAINS(TRANSFORM(orders, c -> c.is_on_sale), TRUE)) AS onsale_orders,
    -- TRANSFORM to 1/0 and sum: a NULL price counts 0, just as FILTER drops it
    -- ARRAY_SUM is PrestoDB-only (Trino lacks it); REDUCE is portable.
    SUM(REDUCE(
        TRANSFORM(
            COALESCE(orders, ARRAY[]),
            c -> IF(c.unit_price > 100, 1, 0)
        ),
        0, (s, x) -> s + x, s -> s
    )) AS expensive_items
FROM events
WHERE ds = '2026-11-18'
GROUP BY 1;

-- 3. Existence rewrite in isolation (Exercise 13.3 form): ANY_MATCH over a
-- wide items array becomes TRANSFORM + CONTAINS, with the property on.
SELECT
    COUNT_IF(CONTAINS(TRANSFORM(items, i -> i.status = 'returned'), TRUE)) AS orders_with_returns
FROM events
WHERE ds = '2026-11-18';

-- 4. Read fields, not structs: the IF form reads only the two fields,
-- while COALESCE(struct_a, struct_b).f reads both structs whole.
--   IF(a IS NULL, b.f, a.f)
