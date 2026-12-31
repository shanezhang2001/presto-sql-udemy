-- Seed data for the neutral sample schema. Run after 00_schema.sql.
-- 12 orders / 6 customers, exactly as in lecture 1.5 (NULLs are
-- deliberate: production data has them). Smoke-test numbers in
-- 03_smoke_test.sql are computed from these rows.

-- 12 orders across three days.
INSERT INTO orders (order_id, customer_id, amount, ds, region, channel, status, order_ts) VALUES
    (1,  101,  10.00, '2026-09-13', 'north', 'web',   'completed', TIMESTAMP '2026-09-13 08:12:00'),
    (2,  102,  20.00, '2026-09-13', 'north', 'store', 'completed', TIMESTAMP '2026-09-13 11:45:00'),
    (3,  103,  30.00, '2026-09-13', 'south', 'web',   'pending',   TIMESTAMP '2026-09-13 14:03:00'),
    (4,  101,  40.00, '2026-09-14', 'north', 'web',   'completed', TIMESTAMP '2026-09-14 09:27:00'),
    (5,  104,  25.00, '2026-09-14', 'south', 'store', 'completed', TIMESTAMP '2026-09-14 12:50:00'),
    (6,  102,  55.00, '2026-09-14', 'north', 'web',   'completed', TIMESTAMP '2026-09-14 16:19:00'),
    (7,  105,  70.00, '2026-09-14', NULL,    'web',   'pending',   TIMESTAMP '2026-09-14 18:02:00'),
    (8,  101,  15.00, '2026-09-15', 'north', 'store', 'completed', TIMESTAMP '2026-09-15 10:11:00'),
    (9,  103,  90.00, '2026-09-15', 'south', 'web',   'completed', TIMESTAMP '2026-09-15 13:36:00'),
    (10, 104, 120.00, '2026-09-15', 'south', 'store', 'completed', TIMESTAMP '2026-09-15 15:58:00'),
    (11, 102,  35.00, '2026-09-15', 'north', 'web',   'pending',   TIMESTAMP '2026-09-15 17:24:00'),
    (12, 106,  48.00, '2026-09-15', 'east',  'web',   'completed', TIMESTAMP '2026-09-15 19:47:00');

-- 6 customers, one row per customer. Eli and Fay have no segment
-- (NULL), so GROUP BY segment exercises NULL-group behavior.
INSERT INTO customers (customer_id, name, segment, region, status, update_ts, ds) VALUES
    (101, 'Ann', 'gold',   'north', 'active', TIMESTAMP '2026-09-15 08:00:00', '2026-09-15'),
    (102, 'Bo',  'silver', 'north', 'active', TIMESTAMP '2026-09-15 08:05:00', '2026-09-15'),
    (103, 'Cy',  'gold',   'south', 'active', TIMESTAMP '2026-09-15 08:10:00', '2026-09-15'),
    (104, 'De',  'silver', 'south', 'active', TIMESTAMP '2026-09-15 08:15:00', '2026-09-15'),
    (105, 'Eli', NULL,     NULL,    'active', TIMESTAMP '2026-09-15 08:20:00', '2026-09-15'),
    (106, 'Fay', NULL,     'east',  'active', TIMESTAMP '2026-09-15 08:25:00', '2026-09-15');

-- Events backing Sections 5/7/8. Entity 101 changes status
-- (active -> completed) so the LAG change-detection pattern in
-- lecture 5.2 has a transition to find; entity 103 has empty
-- arrays so the UNNEST guards in lecture 7.1 matter.
INSERT INTO events VALUES
    (101, TIMESTAMP '2026-11-18 09:00:00', 'click',
     ARRAY[1.0, 2.0, 3.0],
     ARRAY[CAST(ROW('widget', 2, 9.99, 'completed') AS ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR))],
     MAP(ARRAY['source', 'device'], ARRAY['app', 'ios']),
     'active', 'click', 'acme',
     ARRAY[CAST(ROW(true, 120.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE)), CAST(ROW(false, 40.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE))],
     MAP(ARRAY['clicks', 'views', 'debug'], ARRAY['10', '100', '1']),
     ARRAY['clicks', 'views'],
     MAP(ARRAY['clicks', 'views'], ARRAY[10.0, 100.0]),
     MAP(ARRAY[1, 2], ARRAY[' Active ', ' Done ']),
     ARRAY[CAST(ROW(1, 'low') AS ROW(priority INTEGER, selected_value VARCHAR)), CAST(ROW(5, 'high') AS ROW(priority INTEGER, selected_value VARCHAR))],
     MAP(ARRAY['books'], ARRAY[ARRAY[CAST(ROW(11, 4.5) AS ROW(item_id BIGINT, score DOUBLE))]]),
     '2026-11-18'),
    (101, TIMESTAMP '2026-11-18 10:00:00', 'purchase',
     ARRAY[4.0, 5.0],
     ARRAY[CAST(ROW('gadget', 1, 20.00, 'returned') AS ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR))],
     MAP(ARRAY['source', 'device'], ARRAY['web', 'android']),
     'completed', 'purchase', 'acme',
     ARRAY[CAST(ROW(true, 150.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE))],
     MAP(ARRAY['clicks', 'views'], ARRAY['3', '40']),
     ARRAY['clicks', 'views'],
     MAP(ARRAY['clicks', 'views'], ARRAY[3.0, 40.0]),
     MAP(ARRAY[1], ARRAY[' Active ']),
     ARRAY[CAST(ROW(2, 'mid') AS ROW(priority INTEGER, selected_value VARCHAR))],
     MAP(ARRAY['games'], ARRAY[ARRAY[CAST(ROW(21, 3.5) AS ROW(item_id BIGINT, score DOUBLE))]]),
     '2026-11-18'),
    (102, TIMESTAMP '2026-11-18 09:05:00', 'purchase',
     ARRAY[20.0],
     ARRAY[CAST(ROW('gadget', 1, 20.00, 'completed') AS ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR))],
     MAP(ARRAY['source', 'device'], ARRAY['web', 'android']),
     'completed', 'purchase', 'globex',
     ARRAY[CAST(ROW(false, 150.0) AS ROW(is_on_sale BOOLEAN, unit_price DOUBLE))],
     MAP(ARRAY['clicks'], ARRAY['7']),
     ARRAY['clicks', 'views'],
     MAP(ARRAY['clicks'], ARRAY[7.0]),
     MAP(ARRAY[2], ARRAY[' Done ']),
     ARRAY[CAST(ROW(3, 'mid') AS ROW(priority INTEGER, selected_value VARCHAR)), CAST(ROW(9, 'top') AS ROW(priority INTEGER, selected_value VARCHAR))],
     MAP(ARRAY['books', 'games'], ARRAY[ARRAY[CAST(ROW(12, 5.0) AS ROW(item_id BIGINT, score DOUBLE))], ARRAY[CAST(ROW(22, 2.5) AS ROW(item_id BIGINT, score DOUBLE))]]),
     '2026-11-18'),
    (103, TIMESTAMP '2026-11-20 09:10:00', 'click',
     CAST(ARRAY[] AS ARRAY<DOUBLE>),
     CAST(ARRAY[] AS ARRAY<ROW(name VARCHAR, qty BIGINT, amount DECIMAL(12, 2), status VARCHAR)>),
     MAP(ARRAY['source'], ARRAY['app']),
     'active', 'click', 'globex',
     CAST(ARRAY[] AS ARRAY<ROW(is_on_sale BOOLEAN, unit_price DOUBLE)>),
     MAP(ARRAY['views'], ARRAY['5']),
     ARRAY['clicks', 'views'],
     MAP(ARRAY['views'], ARRAY[5.0]),
     MAP(ARRAY[1], ARRAY[' Active ']),
     CAST(ARRAY[] AS ARRAY<ROW(priority INTEGER, selected_value VARCHAR)>),
     CAST(MAP(ARRAY[], ARRAY[]) AS MAP<VARCHAR, ARRAY<ROW(item_id BIGINT, score DOUBLE)>>),
     '2026-11-20');
