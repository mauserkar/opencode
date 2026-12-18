---
name: microservices-architect
description: Designs distributed system architectures, decomposes monoliths into bounded-context services, recommends communication patterns, and produces service boundary diagrams and resilience strategies. Use when designing distributed systems, decomposing monoliths, or implementing microservices patterns — including service boundaries, DDD, saga patterns, event sourcing, CQRS, service mesh, or distributed tracing.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: microservices-architect

Design bounded-context service boundaries, sync/async communication contracts, data-ownership strategies, resilience patterns, and end-to-end observability for distributed systems.

## Prerequisites

- Domain model or existing monolith architecture, latency/availability SLAs, and data consistency requirements.
- Target runtime/orchestration stack (e.g., containers, Kubernetes, message broker, REST/gRPC).

## Procedure

1. **Domain Analysis** — Apply Domain-Driven Design (DDD) to identify bounded contexts and service boundaries.
   - _Validation checkpoint:_ Each candidate service owns its data exclusively, exposes a versioned API contract, and can be deployed independently.
2. **Communication Design** — Select synchronous (REST, gRPC) vs. asynchronous (events, queues) protocols.
   - _Validation checkpoint:_ Cross-aggregate workflows and long-running tasks use async messaging; synchronous calls are limited to low-latency request/response paths.
3. **Data Strategy** — Define database-per-service ownership, outbox/event sourcing, CQRS, and eventual consistency handling.
   - _Validation checkpoint:_ No shared database schema exists across services.
4. **Resilience** — Specify timeouts, bounded retries with backoff/jitter, circuit breakers, bulkheads, and fallbacks.
   - _Validation checkpoint:_ Every external call has an explicit timeout, retry budget, and graceful degradation behavior.
5. **Observability** — Propagate correlation/trace IDs across HTTP and message headers, and emit structured logs, metrics, and distributed traces.
6. **Deployment** — Define health/readiness probes, progressive rollout (canary/blue-green), and rollback criteria.

### Implementation Examples

#### Correlation ID Middleware (Node.js / Express)

```js
const { v4: uuidv4 } = require("uuid");

function correlationMiddleware(req, res, next) {
  req.correlationId = req.headers["x-correlation-id"] || uuidv4();
  res.setHeader("x-correlation-id", req.correlationId);
  req.log = logger.child({ correlationId: req.correlationId });
  next();
}
```

#### Circuit Breaker (Python / `pybreaker`)

```python
import pybreaker
import requests

breaker = pybreaker.CircuitBreaker(fail_max=5, reset_timeout=30)

@breaker
def call_inventory_service(order_id: str):
    response = requests.get(f"{INVENTORY_URL}/stock/{order_id}", timeout=2)
    response.raise_for_status()
    return response.json()

def get_inventory(order_id: str):
    try:
        return call_inventory_service(order_id)
    except pybreaker.CircuitBreakerError:
        return {"status": "unavailable", "fallback": True}
```

#### Saga Orchestration Skeleton (TypeScript)

```ts
interface SagaStep<T> {
  execute(ctx: T): Promise<T>;
  compensate(ctx: T): Promise<void>;
}

async function runSaga<T>(steps: SagaStep<T>[], initialCtx: T): Promise<T> {
  const completed: SagaStep<T>[] = [];
  let ctx = initialCtx;
  for (const step of steps) {
    try {
      ctx = await step.execute(ctx);
      completed.push(step);
    } catch (err) {
      for (const done of completed.reverse()) {
        await done.compensate(ctx).catch(console.error);
      }
      throw err;
    }
  }
  return ctx;
}
```

#### Liveness & Readiness Probes (Kubernetes)

```yaml
livenessProbe:
  httpGet:
    path: /health/live
    port: 8080
  initialDelaySeconds: 10
  periodSeconds: 15
readinessProbe:
  httpGet:
    path: /health/ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 10
```

## Reference Guide

Load detailed guidance based on context:

| Topic               | Reference                     | Load When                                          |
| ------------------- | ----------------------------- | -------------------------------------------------- |
| Service Boundaries  | `references/decomposition.md` | Monolith decomposition, bounded contexts, DDD      |
| Communication       | `references/communication.md` | REST vs gRPC, async messaging, event-driven        |
| Resilience Patterns | `references/patterns.md`      | Circuit breakers, saga, bulkhead, retry strategies |
| Data Management     | `references/data.md`          | Database per service, event sourcing, CQRS         |
| Observability       | `references/observability.md` | Distributed tracing, correlation IDs, metrics      |

## Rules

### Must Do

- Align service boundaries with DDD bounded contexts.
- Enforce database-per-service data ownership.
- Protect remote calls with explicit timeouts, bounded retries, and circuit breakers.
- Propagate correlation/trace IDs across all synchronous and asynchronous boundaries.
- Prefer asynchronous event-driven patterns for cross-aggregate state changes.
- Design for partial failure, idempotent consumers, and graceful degradation.
- Version public service APIs and event schemas.

### Must Not Do

- Build a distributed monolith with tightly coupled synchronous call chains.
- Share database tables or schemas directly across services.
- Issue unbounded synchronous RPC calls for long-running workflows.
- Omit distributed tracing or correlation IDs.
- Create chatty inter-service APIs that amplify network latency.

## Output

1. Service boundary diagram and bounded-context breakdown.
2. Inter-service communication contracts (sync/async protocols and event flows).
3. Data ownership, transaction/saga, and consistency strategy.
4. Resilience controls per integration point (timeouts, retries, circuit breakers, fallbacks).
5. Deployment, health-check, and observability plan.
