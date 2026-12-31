-- Lecture 1.2 — What is Presto — and why you'll hear "Trino"
-- Trino is the renamed continuation of the Presto project: same
-- lineage, same architecture, and for this course compatible SQL.
-- Every file in this repo runs on both PrestoDB and Trino (and the
-- same dialect family powers Amazon Athena). Presto is a
-- distributed SQL query engine built for analytics: a coordinator
-- plans the query, workers scan data where it lives (object
-- storage, Hive tables, other databases via connectors), and
-- results stream back interactively.

-- Catalogs are the top level: one engine, many data sources.
-- In this repo everything lives in the memory catalog.
SHOW CATALOGS;

-- Schemas inside the memory catalog (default holds the course data
-- unless you created your own).
SHOW SCHEMAS FROM memory;

-- Tables you will use all course.
SHOW TABLES FROM memory.default;
