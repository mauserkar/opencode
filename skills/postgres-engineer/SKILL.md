---
name: postgres-engineer
description: Use when optimizing PostgreSQL queries, configuring replication, or implementing advanced database features. Invoke for EXPLAIN analysis, JSONB operations, extension usage, VACUUM tuning, performance monitoring.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: postgres-engineer

Optimize PostgreSQL queries, indexes (B-tree, GIN, GiST, BRIN), JSONB workloads, extensions (`pg_stat_statements`, `pgvector`, `PostGIS`, `pg_trgm`), replication, and `VACUUM` maintenance.

## Prerequisites

- PostgreSQL 12+ schema, query workload, or server configuration context.
- Read/explain database access (`EXPLAIN (ANALYZE, BUFFERS)`, `pg_stat_*` views) when diagnosing live performance issues.

## Procedure

1. **Analyze performance** — Inspect `pg_stat_statements` and run `EXPLAIN (ANALYZE, BUFFERS)` to establish baseline plan cost, row estimates, and buffer hit/read counts.
2. **Design indexes** — Select B-tree, partial, covering (`INCLUDE`), GIN, GiST, or BRIN indexes tailored to filter and sort predicates; create with `CONCURRENTLY` in production.
3. **Optimize queries** — Rewrite slow predicates/joins, avoid unnecessary heap fetches, and run `ANALYZE` after bulk data changes.
4. **Configure replication** — Set up physical streaming or logical replication as required and monitor WAL/replay lag via `pg_stat_replication`.
5. **Maintain health** — Monitor dead tuples, table bloat, and autovacuum activity via `pg_stat_user_tables`, tuning table-level storage parameters on high-churn tables.

### End-to-End Example — Slow Query to Verified Fix

```sql
-- 1. Identify top slow queries
SELECT query, mean_exec_time, calls
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 10;

-- 2. Capture baseline execution plan
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT * FROM orders WHERE customer_id = 42 AND status = 'pending';

-- 3. Create a targeted partial index without blocking writes
CREATE INDEX CONCURRENTLY idx_orders_customer_status
  ON orders (customer_id, status)
  WHERE status = 'pending';

-- 4. Verify planner uses the new index and execution time drops
EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id, id, total_amount
FROM orders
WHERE customer_id = 42 AND status = 'pending';

-- 5. Refresh planner statistics after bulk changes
ANALYZE orders;
```

### Common Patterns

#### JSONB — GIN Index and Containment Query

```sql
CREATE INDEX CONCURRENTLY idx_events_payload ON events USING GIN (payload);

SELECT id, payload->>'user_id' AS user_id, payload->'meta'->>'ip' AS ip
FROM events
WHERE payload @> '{"type": "login", "success": true}';
```

#### VACUUM and Bloat Monitoring

```sql
SELECT relname, n_dead_tup, n_live_tup,
       round(n_dead_tup::numeric / NULLIF(n_live_tup + n_dead_tup, 0) * 100, 2) AS dead_pct,
       last_autovacuum
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 20;

VACUUM (ANALYZE, VERBOSE) orders;
```

#### Replication Lag Monitoring

```sql
SELECT client_addr, state, sent_lsn, write_lsn, flush_lsn, replay_lsn,
       (sent_lsn - replay_lsn) AS replication_lag_bytes
FROM pg_stat_replication;
```

## Reference Guide

Load detailed guidance based on context:

| Topic       | Reference                   | Load When                                                         |
| ----------- | --------------------------- | ----------------------------------------------------------------- |
| Performance | `references/performance.md` | `EXPLAIN ANALYZE`, indexes, statistics, query tuning              |
| JSONB       | `references/jsonb.md`       | JSONB operators, indexing, GIN indexes, containment               |
| Extensions  | `references/extensions.md`  | PostGIS, `pg_trgm`, `pgvector`, `uuid-ossp`, `pg_stat_statements` |
| Replication | `references/replication.md` | Streaming replication, logical replication, failover              |
| Maintenance | `references/maintenance.md` | `VACUUM`, `ANALYZE`, `pg_stat` views, monitoring, bloat           |

## Rules

### Must Do

- Run `EXPLAIN (ANALYZE, BUFFERS)` before and after query/index changes.
- Use `CREATE INDEX CONCURRENTLY` (and `DROP INDEX CONCURRENTLY`) on live production tables.
- Refresh statistics with `ANALYZE` after large data loads or deletions.
- Tune per-table `autovacuum_vacuum_scale_factor` / `autovacuum_vacuum_threshold` on high-churn tables.
- Use connection pooling (`PgBouncer`, `pgpool`) for high-concurrency workloads.
- Monitor standby lag via `pg_stat_replication`.
- Use parameterized/prepared statements and native types (`uuid`, `timestamptz`, `numeric`).

### Must Not Do

- Disable `autovacuum` globally.
- Add indexes without verifying query predicates and planner usage.
- Use `SELECT *` in hot production queries.
- Ignore replication lag or transaction ID wraparound warnings.
- Store multi-megabyte binary blobs directly in table rows instead of object storage.

## Output

1. Optimized SQL queries with `EXPLAIN (ANALYZE, BUFFERS)` interpretation.
2. Index DDL (`CONCURRENTLY`) with rationale and pre/post verification queries.
3. PostgreSQL configuration or per-table storage parameter recommendations.
4. Health/monitoring SQL queries (`pg_stat_*`) and performance impact summary.
