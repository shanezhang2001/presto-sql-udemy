# Presto & Trino SQL for Business Analytics — Course SQL

Runnable SQL for every lecture of the Udemy course **Presto & Trino
SQL for Business Analytics** by Shane Zhang: 8 sections, 54
lectures, one `.sql` file per lecture. Every statement runs on
both **PrestoDB** and **Trino** against the in-memory catalog —
see [VERIFICATION.md](VERIFICATION.md).

Companion book repo (same schema, chapter-by-chapter SQL):
[github.com/shanezhang2001/presto-sql](https://github.com/shanezhang2001/presto-sql)

## Option 1 — GitHub Codespaces (no local install)

1. Open this repo on GitHub, click **Code → Codespaces → Create
   codespace on main**. The 2-core machine is enough and is covered
   by the free monthly quota. This repo ships a devcontainer with
   Docker-in-Docker, so the `docker` commands below work as-is.
2. In the codespace terminal, start Trino:

   ```bash
   docker run --name trino -d -p 8080:8080 trinodb/trino:latest
   ```

   First start takes a minute or two while the image downloads and
   the server boots.
3. Open the SQL CLI inside the container:

   ```bash
   docker exec -it trino trino --catalog memory --schema default
   ```

4. Paste the contents of the four `00-setup/` files in order
   (`00_schema.sql`, `01_seed_data.sql`,
   `02_seed_lecture_tables.sql`, `03_smoke_test.sql`), then paste
   any lecture file. The smoke test states its expected results —
   if they match, you are set up.
5. `http://localhost:8080` (forwarded by Codespaces) is the Trino
   **status UI only** — query list and cluster health, no SQL
   editor. Run SQL in the CLI above.
6. When you finish, **stop or delete the codespace**
   (github.com/codespaces) to save your free quota. Data in the
   memory catalog does not survive a restart — re-run `00-setup`
   next time; it is idempotent.

Prefer PrestoDB? Swap the image:
`docker run --name presto -d -p 8080:8080 prestodb/presto:latest`,
then `docker exec -it presto presto --catalog memory --schema default`.
All course SQL runs unchanged on either engine.

## Option 2 — Docker on your own machine

Same commands as above, in your local terminal, with Docker
Desktop (or any Docker engine) installed. Clone this repo first so
the `.sql` files are on disk:

```bash
git clone https://github.com/shanezhang2001/presto-sql-udemy.git
docker run --name trino -d -p 8080:8080 trinodb/trino:latest
docker exec -it trino trino --catalog memory --schema default
```

## Option 3 — Athena or your company's cluster

The dialect is the same. Create the sample tables in a scratch
database/schema you own (drop the `memory` catalog assumptions),
and note the production differences below — on a Hive/Glue-backed
table the `partitioned_by` forms in the comments are the real DDL.

## Memory-catalog notes (read once)

- **No `partitioned_by`**: production DDL such as
  `CREATE TABLE orders (...) WITH (partitioned_by = ARRAY['ds'])`
  is kept in comments; the runnable form drops the `WITH` clause.
  The schema is unchanged.
- **No `DELETE`** (and no `ADD`/`RENAME`/`DROP COLUMN` on
  PrestoDB): lecture 4.6 shows the portable rewrite-and-swap
  equivalent next to the production form.
- **`ds` is `VARCHAR`** holding ISO `'YYYY-MM-DD'` strings.
  Partition predicates are bare-column string literals:
  `WHERE ds = '2026-09-15'` — never wrap `ds` in a function, never
  compare it to a `DATE`.
- Money is `DECIMAL(12, 2)`, ids are `BIGINT`, `VARCHAR` takes no
  length.
- Intentional-failure demos (the alias-in-`WHERE` error, the
  out-of-order CTE, the swapped `ROW` cast) are comments, so every
  file runs top to bottom. Uncomment one to see its error.
- Lecture 1.5 recreates the core 3-column `customers`; re-run
  `00-setup` afterwards to restore the wider setup version later
  lectures read. A few lectures insert rows (4.5, 6.2) or rebuild
  a table (6.5) — re-running `00-setup` resets everything.

## How to use the files

Run `00-setup/` once, then open the lecture file for the video you
are watching and run it statement by statement. Files are named
`NN-NN-slug.sql` (section-lecture), matching the course order.

## Index

### 00-setup — run first

| File | What it does |
|---|---|
| [00_schema.sql](00-setup/00_schema.sql) | `orders`, `customers`, `events` DDL |
| [01_seed_data.sql](00-setup/01_seed_data.sql) | 12 orders / 6 customers + events |
| [02_seed_lecture_tables.sql](00-setup/02_seed_lecture_tables.sql) | staging, sketches, skew and other lecture tables |
| [03_smoke_test.sql](00-setup/03_smoke_test.sql) | 5 checks with expected results (lecture 1.6) |

### Section 1 — Welcome & Setup

| Lecture | File |
|---|---|
| 1.1 Welcome to the course | [01-01-welcome-to-the-course.sql](section-01-welcome-and-setup/01-01-welcome-to-the-course.sql) |
| 1.2 What is Presto — and why you'll hear "Trino" | [01-02-what-is-presto-and-trino.sql](section-01-welcome-and-setup/01-02-what-is-presto-and-trino.sql) |
| 1.3 Why Presto for business analytics | [01-03-why-presto-for-analytics.sql](section-01-welcome-and-setup/01-03-why-presto-for-analytics.sql) |
| 1.4 How to get the most from this course | [01-04-how-to-use-this-course.sql](section-01-welcome-and-setup/01-04-how-to-use-this-course.sql) |
| 1.5 The neutral sample schema | [01-05-the-neutral-sample-schema.sql](section-01-welcome-and-setup/01-05-the-neutral-sample-schema.sql) |
| 1.6 Setting up your environment | [01-06-setting-up-your-environment.sql](section-01-welcome-and-setup/01-06-setting-up-your-environment.sql) |

### Section 2 — Query Foundations I: SELECT and Named Stages

| Lecture | File |
|---|---|
| 2.1 SELECT recap: clauses and logical order | [02-01-select-recap.sql](section-02-query-foundations-select-and-named-stages/02-01-select-recap.sql) |
| 2.2 Table anatomy and basic data types | [02-02-table-anatomy-and-types.sql](section-02-query-foundations-select-and-named-stages/02-02-table-anatomy-and-types.sql) |
| 2.3 Basic joins primer | [02-03-basic-joins-primer.sql](section-02-query-foundations-select-and-named-stages/02-03-basic-joins-primer.sql) |
| 2.4 Functions batch: aggregates and scalars | [02-04-aggregate-and-scalar-functions.sql](section-02-query-foundations-select-and-named-stages/02-04-aggregate-and-scalar-functions.sql) |
| 2.5 COUNT variants, DISTINCT vs GROUP BY, APPROX | [02-05-count-distinct-approx.sql](section-02-query-foundations-select-and-named-stages/02-05-count-distinct-approx.sql) |
| 2.6 Build queries in named stages: CTEs | [02-06-named-stages-ctes.sql](section-02-query-foundations-select-and-named-stages/02-06-named-stages-ctes.sql) |
| 2.7 Start small with VALUES | [02-07-start-small-with-values.sql](section-02-query-foundations-select-and-named-stages/02-07-start-small-with-values.sql) |

### Section 3 — Query Foundations II: Conditional Analytics and Joins

| Lecture | File |
|---|---|
| 3.1 Conditional analytics: CASE and FILTER | [03-01-case-and-filter.sql](section-03-query-foundations-conditional-analytics-and-joins/03-01-case-and-filter.sql) |
| 3.2 Multiple metrics in one scan | [03-02-multiple-metrics-one-scan.sql](section-03-query-foundations-conditional-analytics-and-joins/03-02-multiple-metrics-one-scan.sql) |
| 3.3 Choose a representative value deliberately | [03-03-representative-values.sql](section-03-query-foundations-conditional-analytics-and-joins/03-03-representative-values.sql) |
| 3.4 Joins and set logic | [03-04-joins-and-set-logic.sql](section-03-query-foundations-conditional-analytics-and-joins/03-04-joins-and-set-logic.sql) |
| 3.5 ON vs WHERE in an outer join | [03-05-on-vs-where-outer-join.sql](section-03-query-foundations-conditional-analytics-and-joins/03-05-on-vs-where-outer-join.sql) |
| 3.6 Anti-joins: NOT EXISTS vs LEFT JOIN | [03-06-anti-joins.sql](section-03-query-foundations-conditional-analytics-and-joins/03-06-anti-joins.sql) |
| 3.7 Join fan-out rules | [03-07-join-fanout-rules.sql](section-03-query-foundations-conditional-analytics-and-joins/03-07-join-fanout-rules.sql) |

### Section 4 — Query Foundations III: NULLs, Types, Deduplication

| Lecture | File |
|---|---|
| 4.1 NULL semantics in Presto/Trino | [04-01-null-semantics.sql](section-04-query-foundations-nulls-types-deduplication/04-01-null-semantics.sql) |
| 4.2 Type semantics: CAST vs TRY_CAST | [04-02-cast-vs-try-cast.sql](section-04-query-foundations-nulls-types-deduplication/04-02-cast-vs-try-cast.sql) |
| 4.3 CONCAT propagates NULL — and what to do about it | [04-03-concat-propagates-null.sql](section-04-query-foundations-nulls-types-deduplication/04-03-concat-propagates-null.sql) |
| 4.4 Deduplication with ROW_NUMBER | [04-04-dedup-row-number.sql](section-04-query-foundations-nulls-types-deduplication/04-04-dedup-row-number.sql) |
| 4.5 Latest-row-per-group selection | [04-05-latest-row-per-group.sql](section-04-query-foundations-nulls-types-deduplication/04-05-latest-row-per-group.sql) |
| 4.6 Partition keys and DDL basics | [04-06-partition-keys-and-ddl.sql](section-04-query-foundations-nulls-types-deduplication/04-06-partition-keys-and-ddl.sql) |

### Section 5 — Analytical Reshaping: Windows and Multi-Level Aggregation

| Lecture | File |
|---|---|
| 5.1 Window functions: OVER and PARTITION BY | [05-01-window-functions-intro.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-01-window-functions-intro.sql) |
| 5.2 ROW_NUMBER, RANK, LAG and LEAD | [05-02-ranking-and-offset-functions.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-02-ranking-and-offset-functions.sql) |
| 5.3 Running totals and the 7-day moving average | [05-03-running-totals-moving-average.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-03-running-totals-moving-average.sql) |
| 5.4 Gaps and islands | [05-04-gaps-and-islands.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-04-gaps-and-islands.sql) |
| 5.5 Reshape with conditional aggregation (pivot) | [05-05-pivot-conditional-aggregation.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-05-pivot-conditional-aggregation.sql) |
| 5.6 Multi-level aggregation: GROUPING SETS, ROLLUP, CUBE | [05-06-grouping-sets-rollup-cube.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-06-grouping-sets-rollup-cube.sql) |
| 5.7 JSON_EXTRACT_SCALAR for quick semi-structured reads | [05-07-json-extract-scalar.sql](section-05-analytical-reshaping-windows-and-multi-level-aggregation/05-07-json-extract-scalar.sql) |

### Section 6 — Dimensional Modeling: Staging, Dim, Fact, Dashboard

| Lecture | File |
|---|---|
| 6.1 Dimensional modeling concepts | [06-01-dimensional-modeling-concepts.sql](section-06-dimensional-modeling-staging-dim-fact-dashboard/06-01-dimensional-modeling-concepts.sql) |
| 6.2 Staging tables | [06-02-staging-tables.sql](section-06-dimensional-modeling-staging-dim-fact-dashboard/06-02-staging-tables.sql) |
| 6.3 Dimension tables | [06-03-dimension-tables.sql](section-06-dimensional-modeling-staging-dim-fact-dashboard/06-03-dimension-tables.sql) |
| 6.4 Fact tables | [06-04-fact-tables.sql](section-06-dimensional-modeling-staging-dim-fact-dashboard/06-04-fact-tables.sql) |
| 6.5 Dashboard tables and the full pipeline | [06-05-dashboard-tables-pipeline.sql](section-06-dimensional-modeling-staging-dim-fact-dashboard/06-05-dashboard-tables-pipeline.sql) |

### Section 7 — Complex and Semi-Structured Data

| Lecture | File |
|---|---|
| 7.1 Arrays and UNNEST — with the NULL-array guard | [07-01-arrays-and-unnest.sql](section-07-complex-and-semi-structured-data/07-01-arrays-and-unnest.sql) |
| 7.2 Maps | [07-02-maps.sql](section-07-complex-and-semi-structured-data/07-02-maps.sql) |
| 7.3 ROW types | [07-03-row-types.sql](section-07-complex-and-semi-structured-data/07-03-row-types.sql) |
| 7.4 Advanced complex-type patterns | [07-04-advanced-complex-types.sql](section-07-complex-and-semi-structured-data/07-04-advanced-complex-types.sql) |
| 7.5 Dates and strings | [07-05-dates-and-strings.sql](section-07-complex-and-semi-structured-data/07-05-dates-and-strings.sql) |
| 7.6 JSON functions | [07-06-json-functions.sql](section-07-complex-and-semi-structured-data/07-06-json-functions.sql) |
| 7.7 Bitmasks | [07-07-bitmasks.sql](section-07-complex-and-semi-structured-data/07-07-bitmasks.sql) |
| 7.8 Pseudonymization | [07-08-pseudonymization.sql](section-07-complex-and-semi-structured-data/07-08-pseudonymization.sql) |

### Section 8 — Scale and Production

| Lecture | File |
|---|---|
| 8.1 Distributions and percentiles | [08-01-distributions-and-percentiles.sql](section-08-scale-and-production/08-01-distributions-and-percentiles.sql) |
| 8.2 APPROX_PERCENTILE | [08-02-approx-percentile.sql](section-08-scale-and-production/08-02-approx-percentile.sql) |
| 8.3 When COUNT(DISTINCT) runs out of memory: sketches | [08-03-sketches.sql](section-08-scale-and-production/08-03-sketches.sql) |
| 8.4 Performance engineering: partition pruning and type mismatches | [08-04-partition-pruning.sql](section-08-scale-and-production/08-04-partition-pruning.sql) |
| 8.5 Performance engineering: joins, skew, and OOM | [08-05-joins-skew-oom.sql](section-08-scale-and-production/08-05-joins-skew-oom.sql) |
| 8.6 Byte-parity validation with CHECKSUM(ROW(...)) | [08-06-checksum-validation.sql](section-08-scale-and-production/08-06-checksum-validation.sql) |
| 8.7 Performance engineering: read only the struct fields you use | [08-07-subfield-pushdown.sql](section-08-scale-and-production/08-07-subfield-pushdown.sql) |
| 8.8 Course wrap-up and next steps | [08-08-course-wrap-up.sql](section-08-scale-and-production/08-08-course-wrap-up.sql) |
