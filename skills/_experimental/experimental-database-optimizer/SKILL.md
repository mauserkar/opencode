---
name: experimental-database-optimizer
description: Optimizes database queries and improves performance across PostgreSQL and MySQL systems. Use when investigating slow queries, analyzing execution plans, or optimizing database performance. Invoke for index design, query rewrites, configuration tuning, partitioning strategies, lock contention resolution.
license: MIT
metadata:
  version: "1.1.1"
---

# Skill: experimental-database-optimizer

Diagnose slow queries, analyze execution plans, design index and partitioning strategies, and tune PostgreSQL and MySQL performance.

## Prerequisites

- Target database engine and version (PostgreSQL or MySQL), schema definitions, and slow queries or workload metrics.
- Non-production environment or read-only `EXPLAIN` access for baseline measurement before applying changes.

## Procedure

1. **Analyze Performance** — Capture baseline metrics and run `EXPLAIN (ANALYZE, BUFFERS)` / `EXPLAIN FORMAT=JSON` before making any changes.
2. **Identify Bottlenecks** — Locate sequential scans on large tables, stale statistics, missing indexes, disk spills, lock contention, or suboptimal configuration parameters.
3. **Design Solutions** — Formulate targeted index strategies, query rewrites, partitioning, or configuration adjustments.
4. **Implement Changes** — Apply optimizations one at a time in non-production first, monitoring write amplification and replication lag after each step.
5. **Validate Results** — Re-run `EXPLAIN ANALYZE`, compare plan costs, buffer hits, and wall-clock latency against baseline, and document the results.

> Always test changes in non-production first. Revert immediately if write performance degrades or replication lag increases.

### Common Operations & Examples

#### Identify Top Slow Queries (PostgreSQL)

```sql
-- Requires pg_stat_statements extension
SELECT query,
       calls,
       round(total_exec_time::numeric, 2)  AS total_ms,
       round(mean_exec_time::numeric, 2)   AS mean_ms,
       round(stddev_exec_time::numeric, 2) AS stddev_ms,
       rows
FROM   pg_stat_statements
ORDER  BY mean_exec_time DESC
LIMIT  20;
```

#### Capture an Execution Plan

```sql
-- Use BUFFERS to expose cache hit vs. disk read ratio
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT o.id, c.name
FROM   orders o
JOIN   customers c ON c.id = o.customer_id
WHERE  o.status = 'pending'
  AND  o.created_at > now() - interval '7 days';
```

#### Reading EXPLAIN Output — Key Patterns

| Pattern                                 | Symptom                                  | Typical Remedy                                |
| --------------------------------------- | ---------------------------------------- | --------------------------------------------- |
| `Seq Scan` on large table               | High row estimate, no filter selectivity | Add B-tree index on filter column             |
| `Nested Loop` with large outer set      | Exponential row growth in inner loop     | Consider Hash Join; index inner join key      |
| `cost=... rows=1` but actual rows=50000 | Stale statistics                         | Run `ANALYZE <table>;`                        |
| `Buffers: hit=10 read=90000`            | Low buffer cache hit rate                | Increase `shared_buffers`; add covering index |
| `Sort Method: external merge`           | Sort spilling to disk                    | Increase `work_mem` for the session           |

#### Create a Covering Index

```sql
-- Covers the filter AND the projected columns, eliminating a heap fetch
CREATE INDEX CONCURRENTLY idx_orders_status_created_covering
    ON orders (status, created_at)
    INCLUDE (customer_id, total_amount);
```

#### Validate Improvement

```sql
-- Before optimization: save plan & timing
EXPLAIN (ANALYZE, BUFFERS) <query>;   -- note "Execution Time: X ms"

-- After optimization: compare
EXPLAIN (ANALYZE, BUFFERS) <query>;   -- target meaningful reduction in cost & time

-- Confirm index is actually used
SELECT indexname, idx_scan, idx_tup_read, idx_tup_fetch
FROM   pg_stat_user_indexes
WHERE  relname = 'orders';
```

#### MySQL: Find Slow Queries

```sql
-- Inspect slow query log candidates
SELECT * FROM performance_schema.events_statements_summary_by_digest
ORDER  BY SUM_TIMER_WAIT DESC
LIMIT  20;

-- Execution plan
EXPLAIN FORMAT=JSON
SELECT * FROM orders WHERE status = 'pending' AND created_at > NOW() - INTERVAL 7 DAY;
```

## Reference Guide

Load detailed guidance based on context:

| Topic                 | Reference                           | Load When                               |
| --------------------- | ----------------------------------- | --------------------------------------- |
| Query Optimization    | `references/query-optimization.md`  | Analyzing slow queries, execution plans |
| Index Strategies      | `references/index-strategies.md`    | Designing indexes, covering indexes     |
| PostgreSQL Tuning     | `references/postgresql-tuning.md`   | PostgreSQL-specific optimizations       |
| MySQL Tuning          | `references/mysql-tuning.md`        | MySQL-specific optimizations            |
| Monitoring & Analysis | `references/monitoring-analysis.md` | Performance metrics, diagnostics        |

## Rules

### Must Do

- Capture `EXPLAIN (ANALYZE, BUFFERS)` output **before** optimizing to establish a baseline.
- Measure performance before and after every individual change.
- Create indexes with `CONCURRENTLY` (PostgreSQL) or online DDL (MySQL) to avoid table locks.
- Test in non-production and roll back if write performance or replication lag worsens.
- Document optimization decisions with before/after metrics.
- Run `ANALYZE` after bulk data changes to refresh planner statistics.

### Must Not Do

- Apply optimizations without a measured baseline.
- Create redundant or unused indexes.
- Apply multiple unmeasured changes simultaneously (prevents attributing impact).
- Ignore write amplification caused by additional indexes.
- Neglect `VACUUM` or statistics maintenance.

## Output

1. Performance analysis with baseline metrics (execution time, plan cost, buffer hit ratio).
2. Identified bottlenecks and root causes backed by `EXPLAIN` evidence.
3. Optimization strategy with incremental changes.
4. Implementation SQL and configuration changes.
5. Validation queries to verify improvement.
6. Ongoing monitoring recommendations.
