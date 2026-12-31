-- Lecture 5.1 — Window functions: OVER and PARTITION BY
-- Adapted from "Presto SQL for Business Analytics", §6 "Start here: ranking within a group".
-- Sample data is inlined so the demo runs standalone.

WITH customer_totals(customer_id, region, amount) AS (
    VALUES
        (1, 'west', 500.0),
        (2, 'west', 700.0),
        (3, 'west', 700.0),
        (4, 'east', 900.0),
        (5, 'east', 400.0),
        (6, 'east', 600.0),
        (7, 'north', 250.0),
        (8, 'north', 800.0)
),
ranked AS (
    SELECT
        customer_id,
        region,
        amount,
        ROW_NUMBER() OVER (
            PARTITION BY region
            ORDER BY amount DESC, customer_id
        ) AS row_position,
        DENSE_RANK() OVER (
            PARTITION BY region
            ORDER BY amount DESC
        ) AS amount_rank
    FROM customer_totals
)
SELECT *
FROM ranked
WHERE row_position <= 5
ORDER BY region, row_position;
