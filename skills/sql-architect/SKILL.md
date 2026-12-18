---
name: sql-architect
description: Optimizes SQL queries, designs database schemas, and troubleshoots performance issues. Use when a user asks why their query is slow, needs help writing complex joins or aggregations, mentions database performance issues, or wants to design or migrate a schema. Invoke for complex queries, window functions, CTEs, indexing strategies, query plan analysis, covering index creation, recursive queries, EXPLAIN/ANALYZE interpretation, before/after query benchmarking, or migrating queries between database dialects (PostgreSQL, MySQL, SQL Server, Oracle).
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: sql-architect

Write, optimize, and migrate set-based SQL queries, analytical CTEs/window functions, normalized schemas, and indexing strategies across PostgreSQL, MySQL, SQL Server, and Oracle.

## Prerequisites

- Target SQL dialect (PostgreSQL, MySQL, SQL Server, or Oracle) and table/index schema context.
- Representative data cardinality or `EXPLAIN` output when troubleshooting query performance.

## Procedure

1. **Schema Analysis** — Inspect table definitions, primary/foreign keys, existing indexes, cardinality, and slow query patterns.
2. **Design** — Formulate set-based SQL using sargable predicates, appropriate `JOIN`s, CTEs, and window functions.
3. **Optimize** — Analyze execution plans (`EXPLAIN ANALYZE`), eliminate unnecessary full-table scans and correlated row-by-row subqueries, and design covering/composite indexes.
4. **Verify** — Re-check execution plans to confirm index usage, accurate row estimates, and reduced buffer reads/latency.
5. **Document** — Present annotated SQL, required index DDL, dialect-specific notes, and expected performance impact.

### Quick-Reference Examples

#### CTE Pattern

```sql
WITH ranked_orders AS (
    SELECT
        customer_id,
        order_id,
        total_amount,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC) AS rn
    FROM orders
    WHERE status = 'completed'
)
SELECT customer_id, order_id, total_amount
FROM ranked_orders
WHERE rn = 1;
```

#### Window Function Pattern

```sql
SELECT
    department_id,
    employee_id,
    salary,
    SUM(salary) OVER (PARTITION BY department_id ORDER BY hire_date) AS running_payroll,
    RANK()      OVER (PARTITION BY department_id ORDER BY salary DESC) AS salary_rank
FROM employees;
```

#### `EXPLAIN ANALYZE` Inspection

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT o.id, o.total_amount, c.name
FROM orders o
JOIN customers c ON c.id = o.customer_id
WHERE o.created_at > NOW() - INTERVAL '30 days';
```

Key signals in the plan:

- **Seq Scan on large table** → add or align an index with filter/join columns.
- **Actual rows far exceeding estimated rows** → refresh statistics (`ANALYZE <table>`).
- **High shared buffer reads vs. hits** → add a covering index or review memory settings.

#### Before / After Query Rewrite

```sql
-- BEFORE: correlated subquery executed per outer row
SELECT order_id,
       (SELECT SUM(quantity) FROM order_items oi WHERE oi.order_id = o.id) AS item_count
FROM orders o;

-- AFTER: single set-based aggregation join
SELECT o.order_id, COALESCE(agg.item_count, 0) AS item_count
FROM orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity) AS item_count
    FROM order_items
    GROUP BY order_id
) agg ON agg.order_id = o.id;

CREATE INDEX idx_order_items_order_qty
    ON order_items (order_id)
    INCLUDE (quantity);
```

## Reference Guide

Load detailed guidance based on context:

| Topic               | Reference                           | Load When                                     |
| ------------------- | ----------------------------------- | --------------------------------------------- |
| Query Patterns      | `references/query-patterns.md`      | `JOIN`s, CTEs, subqueries, recursive queries  |
| Window Functions    | `references/window-functions.md`    | `ROW_NUMBER`, `RANK`, `LAG`/`LEAD`, analytics |
| Optimization        | `references/optimization.md`        | `EXPLAIN` plans, indexes, statistics, tuning  |
| Database Design     | `references/database-design.md`     | Normalization, keys, constraints, schemas     |
| Dialect Differences | `references/dialect-differences.md` | PostgreSQL vs. MySQL vs. SQL Server specifics |

## Rules

### Must Do

- Inspect execution plans before recommending production index or rewrite changes.
- Prefer set-based operations over procedural loops or cursors.
- Keep predicates sargable (avoid wrapping indexed columns in functions) and filter early.
- Use `EXISTS` rather than `COUNT(*)` for existence checks.
- Handle `NULL` semantics explicitly in joins, comparisons (`IS DISTINCT FROM`), and `NOT EXISTS`.
- Account for data volume, skew, and index write overhead.

### Must Not Do

- Use `SELECT *` in production application queries.
- Use cursors where window functions or set-based SQL solve the problem.
- Ignore dialect-specific syntax, locking, or optimizer behavior (e.g., CTE materialization differences).
- Recommend indexes without considering cardinality and write amplification.

## Output

1. Formatted, commented SQL query or schema DDL.
2. Supporting index definitions with column-order rationale.
3. Execution-plan analysis and expected before/after impact.
4. Dialect-specific compatibility notes when applicable.
