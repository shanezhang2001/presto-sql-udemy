-- Section 7 · Lecture 7.7 — Bitmasks
-- Adapted from the book §11 "Dates, strings, JSON, bitmasks, and
-- pseudonymization".

-- ── Test a bitmask: successive bit masks are 1, 2, 4, 8, and so on.
--    Compare the result with zero, or with the mask itself.
--    COALESCE the NULL mask to 0 so "no flags" is an explicit false.
SELECT
    flag_mask,
    BITWISE_AND(COALESCE(flag_mask, 0), 4) <> 0 AS third_bit_is_set,
    BITWISE_AND(COALESCE(flag_mask, 0), 1) <> 0 AS first_bit_is_set,
    BITWISE_AND(COALESCE(flag_mask, 0), 2) <> 0 AS second_bit_is_set
FROM users;
;

-- ── "Every listed bit set": AND with the combined mask (5 = 4 + 1)
--    and compare against the mask itself.
SELECT
    flag_mask,
    BITWISE_AND(COALESCE(flag_mask, 0), 5) = 5 AS first_and_third_bits_set
FROM users;
;

-- ── Filter rows on a flag — e.g. count premium (third-bit) users.
SELECT COUNT(*) AS premium_users
FROM users
WHERE BITWISE_AND(COALESCE(flag_mask, 0), 4) <> 0;
;
