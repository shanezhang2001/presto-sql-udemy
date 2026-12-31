-- Section 3, Lecture 3.7 — Join fan-out rules: diagnose and prevent
-- Adapted from the book's "Recap: join fan-out rules", Query 34
-- (diagnose duplicates) and Query 37 (dedupe before joining).

-- 1. LEFT JOIN with a UNIQUE right side: no fan-out, no matter how
--    often the left key repeats. Exactly the left side comes back.
WITH left_t(id, val) AS (
    VALUES (1, 'a'), (1, 'b'), (2, 'c')     -- id = 1 repeats on the left
),
right_unique(id, tag) AS (
    VALUES (1, 'x'), (2, 'y')                -- unique on id
)
SELECT l.id, l.val, r.tag
FROM left_t l
LEFT JOIN right_unique r ON l.id = r.id
ORDER BY 1, 2;
-- Expected: (1,'a','x'), (1,'b','x'), (2,'c','y')

-- 2. Duplicate keys on the multiplied side fan out: two left rows
--    become three output rows. Summing an amount after this join
--    would double-count the left row that matched twice.
WITH left_t(id, val) AS (
    VALUES (1, 'a'), (2, 'b')
),
right_dup(id, tag) AS (
    VALUES (1, 'x'), (1, 'y'), (2, 'z')     -- id = 1 repeats on the right
)
SELECT l.id, l.val, r.tag
FROM left_t l
INNER JOIN right_dup r ON l.id = r.id
ORDER BY 1, 2, 3;
-- Expected: (1,'a','x'), (1,'a','y'), (2,'b','z')

-- 3. Diagnose: find duplicate keys on the input you are about to join
--    (adapted from the book's Query 34 duplicate diagnosis).
WITH customers(customer_id, update_ts) AS (
    VALUES
        (101, TIMESTAMP '2026-09-15 10:00:00'),
        (101, TIMESTAMP '2026-09-15 12:00:00'),
        (102, TIMESTAMP '2026-09-15 09:00:00')
)
SELECT customer_id, COUNT(*) AS row_count
FROM customers
GROUP BY 1
HAVING COUNT(*) > 1
ORDER BY row_count DESC;
-- Expected: customer 101 with row_count 2.

-- 4. Prevent: deduplicate the join key BEFORE joining, with
--    SELECT DISTINCT, GROUP BY, or ROW_NUMBER() picking one winner.
WITH left_t(id, val) AS (
    VALUES (1, 'a'), (2, 'b')
),
right_dup(id, tag) AS (
    VALUES (1, 'x'), (1, 'y'), (2, 'z')
),
right_dedup AS (
    SELECT id, MAX(tag) AS tag
    FROM right_dup
    GROUP BY 1
)
SELECT l.id, l.val, r.tag
FROM left_t l
LEFT JOIN right_dedup r ON l.id = r.id
ORDER BY 1, 2;
-- Expected: (1,'a','y'), (2,'b','z')

-- 5. Production form: dedupe with ROW_NUMBER() picking the latest row
--    per key (adapted from the book's Query 37).
WITH unique_customers AS (
    SELECT *
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY update_ts DESC
            ) AS rn
        FROM customers
        WHERE ds = '2026-09-15'
    )
    WHERE rn = 1
)
SELECT o.order_id, c.segment
FROM orders o
LEFT JOIN unique_customers c
    ON o.customer_id = c.customer_id
ORDER BY o.order_id;
