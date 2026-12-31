# Verification — 2026-12-30 (real PrestoDB + Trino)

Method: statement-by-statement via HTTP API, catalog `memory`,
against local servers (Trino 484, PrestoDB 0.300).

- **Primary run**: fresh schema per lecture — all four `00-setup`
  files, then the lecture. Setup counted once in totals.
- **Sequential run**: one schema, setup then lectures 1.1 → 8.8 in
  course order. Lecture 1.5 recreates the core 3-column
  `customers`, so `00-setup` is re-run right after it (as the
  README instructs); that second setup is included in the
  sequential total. Lectures that insert or rebuild (4.5 inserts
  into `orders`, 6.2 inserts into `reject_orders`, 6.5 rebuilds
  `dash_orders_rollup`, 4.6 creates/renames scratch tables) pass
  in sequence as-is.
- Intentional-failure demos and production-only forms
  (`partitioned_by`, `DELETE`, `ADD`/`RENAME`/`DROP COLUMN`) are
  comments next to runnable memory-catalog equivalents, not counted.

## Results

- **Trino 484: 328/328 pass** primary (setup 69/69, lectures
  259/259); **397/397** sequential.
- **PrestoDB 0.300: 328/328 pass** primary (setup 69/69, lectures
  259/259); **397/397** sequential.

Per file (both engines, primary): setup 6+3+54+6;
1.1 2/2, 1.2 3/3, 1.3 3/3, 1.4 3/3, 1.5 6/6, 1.6 6/6;
2.1 8/8, 2.2 7/7, 2.3 5/5, 2.4 5/5, 2.5 3/3, 2.6 4/4, 2.7 4/4;
3.1 2/2, 3.2 3/3, 3.3 3/3, 3.4 6/6, 3.5 4/4, 3.6 5/5, 3.7 5/5;
4.1 11/11, 4.2 6/6, 4.3 7/7, 4.4 4/4, 4.5 4/4, 4.6 26/26;
5.1 1/1, 5.2 4/4, 5.3 3/3, 5.4 1/1, 5.5 4/4, 5.6 4/4, 5.7 3/3;
6.1 4/4, 6.2 3/3, 6.3 3/3, 6.4 1/1, 6.5 4/4;
7.1 8/8, 7.2 5/5, 7.3 5/5, 7.4 8/8, 7.5 5/5, 7.6 4/4, 7.7 3/3,
7.8 3/3;
8.1 3/3, 8.2 5/5, 8.3 2/2, 8.4 7/7, 8.5 7/7, 8.6 6/6, 8.7 3/3,
8.8 5/5.

Smoke-test numbers preserved from the course: 12 orders /
6 customers; 2026-09-15 region totals south 210.00, north 50.00,
east 48.00; segment totals gold 5/185.00, silver 5/255.00,
NULL 2/118.00.

## Fixes applied to the course SQL (both engines)

- 1.5: `WITH (partitioned_by ...)` fails the memory catalog —
  production form in comments, runnable form without it,
  `DROP TABLE IF EXISTS` for re-runs, `ds` stays `VARCHAR`.
- 2.1 / 2.6 / 7.3: intentional-failure demos (alias in `WHERE`,
  out-of-order CTE, swapped `ROW` cast) kept as comments with a
  runnable corrected version where the lecture has one.
- 4.3: `CONCAT_WS` does not exist on PrestoDB 0.300 — portable
  `ARRAY_JOIN(FILTER(...))` equivalent, Trino form in comments.
- 4.5: `WITH ... INSERT` → `INSERT INTO ... WITH ... SELECT`, with
  an explicit column list pinning the course `orders` column order.
- 6.2: reject-pattern insert uncommented (seeded `reject_orders`);
  `CAST(CURRENT_TIMESTAMP AS TIMESTAMP)` (timestamptz on PrestoDB).
- 6.3 / 3.5 / 3.7 / 5.6: commented demos made runnable against the
  seeded tables.
- 6.5: dash-table CTAS made runnable (memory form; production
  `partitioned_by` in comments).
- 7.1: `LEFT JOIN UNNEST` (PrestoDB rejects it) → `CROSS JOIN
  UNNEST` with NULL/empty-array guard; subquery-in-`VALUES` (×2) →
  precomputed CTE.
- 7.3 / 8.7: `ARRAY_SUM` (Trino lacks it) → `REDUCE`.
- 7.4: `MAP_UNION_SUM` (Trino lacks it) → unnest + `SUM` +
  `MAP_AGG`; PrestoDB form in comments.
- 7.5: bare-column fragment → inline sample CTE; `LIKE` on a
  `BIGINT` id → cast to `VARCHAR` first.
- 7.6: `"json_value"` quoted (`JSON_VALUE` is reserved in Trino).
- 8.1: `QUANTILE_AT_VALUE(TDIGEST_AGG(...))` (Trino fails) →
  `QDIGEST_AGG`.
- 8.2: persisted sketch `TDIGEST_AGG` / `CAST(... AS
  TDIGEST(DOUBLE))` (Trino rejects the type) → `QDIGEST_AGG` /
  `QDIGEST(DOUBLE)`; setup seed renamed to `metric_qdigest`.
- 8.4: salting demo's `SELECT ...` placeholder completed.
- Setup reconciliation: course `orders` column order kept;
  `customers` widened with `region`/`status`/`update_ts`/`ds`
  (later lectures read them); `events` widened with the Section 7
  complex-typed columns; lecture tables seeded in
  `02_seed_lecture_tables.sql` (staging, measurements with
  weight/region/ds, checksum pair, dash rollup, skewed
  `large_fact` + `unique_dimension`, stored HLL/qdigest sketches,
  users, staging JSON, pseudonymized orders).
