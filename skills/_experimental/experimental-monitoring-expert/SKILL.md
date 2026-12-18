---
name: experimental-monitoring-expert
description: Configures monitoring systems, implements structured logging pipelines, creates Prometheus/Grafana dashboards, defines alerting rules, and instruments distributed tracing. Implements Prometheus/Grafana stacks, conducts load testing, performs application profiling, and plans infrastructure capacity. Use when setting up application monitoring, adding observability to services, debugging production issues with logs/metrics/traces, running load tests with k6 or Artillery, profiling CPU/memory bottlenecks, or forecasting capacity needs.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: experimental-monitoring-expert

Instrument services with structured logs, Prometheus metrics, and OpenTelemetry traces; build RED/USE dashboards and low-noise alerting rules; and run load tests, profiling, and capacity planning.

## Prerequisites

- Target application runtime/services and observability stack (e.g., Prometheus, Grafana, OpenTelemetry/OTLP, structured JSON logging, k6/Artillery).
- Defined critical user journeys, latency/availability targets, or performance bottlenecks to investigate.

## Procedure

1. **Assess** — Identify critical paths, SLIs, resource bottlenecks, and business metrics that require visibility.
2. **Instrument** — Add structured JSON logging with correlation IDs, Prometheus counters/gauges/histograms, and OpenTelemetry spans.
3. **Collect** — Configure scrape targets, log shipping, and OTLP collectors; verify telemetry arrives cleanly before building alerts.
4. **Visualize** — Create dashboards structured around RED (Rate, Errors, Duration) for request-driven services and USE (Utilization, Saturation, Errors) for resources.
5. **Alert & test** — Define actionable symptom-based alerts, run load/profiling benchmarks where needed, and verify alert thresholds avoid false-positive floods.

### Quick-Start Examples

#### Structured Logging (Node.js / Pino)

```js
import pino from "pino";

const logger = pino({ level: "info" });

// Structured fields with correlation ID
logger.info(
  { requestId: req.id, userId: req.user.id, durationMs: elapsed },
  "order.created",
);
```

#### Prometheus Metrics (Node.js)

```js
import { Counter, Histogram, register } from "prom-client";

const httpRequests = new Counter({
  name: "http_requests_total",
  help: "Total HTTP requests",
  labelNames: ["method", "route", "status"],
});

const httpDuration = new Histogram({
  name: "http_request_duration_seconds",
  help: "HTTP request latency",
  labelNames: ["method", "route"],
  buckets: [0.05, 0.1, 0.3, 0.5, 1, 2, 5],
});

app.use((req, res, next) => {
  const end = httpDuration.startTimer({ method: req.method, route: req.path });
  res.on("finish", () => {
    httpRequests.inc({
      method: req.method,
      route: req.path,
      status: res.statusCode,
    });
    end();
  });
  next();
});

app.get("/metrics", async (req, res) => {
  res.set("Content-Type", register.contentType);
  res.end(await register.metrics());
});
```

#### OpenTelemetry Tracing (Node.js)

```js
import { NodeSDK } from "@opentelemetry/sdk-node";
import { OTLPTraceExporter } from "@opentelemetry/exporter-trace-otlp-http";
import { SpanStatusCode, trace } from "@opentelemetry/api";

const sdk = new NodeSDK({
  traceExporter: new OTLPTraceExporter({ url: "http://jaeger:4318/v1/traces" }),
});
sdk.start();

const tracer = trace.getTracer("order-service");
async function processOrder(orderId) {
  const span = tracer.startSpan("order.process");
  span.setAttribute("order.id", orderId);
  try {
    const result = await db.saveOrder(orderId);
    span.setStatus({ code: SpanStatusCode.OK });
    return result;
  } catch (err) {
    span.recordException(err);
    span.setStatus({ code: SpanStatusCode.ERROR });
    throw err;
  } finally {
    span.end();
  }
}
```

#### Prometheus Alerting Rule

```yaml
groups:
  - name: api.rules
    rules:
      - alert: HighErrorRate
        expr: |
          rate(http_requests_total{status=~"5.."}[5m])
          / rate(http_requests_total[5m]) > 0.05
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Error rate above 5% on {{ $labels.route }}"
```

#### k6 Load Test

```js
import http from "k6/http";
import { check, sleep } from "k6";

export const options = {
  stages: [
    { duration: "1m", target: 50 },
    { duration: "5m", target: 50 },
    { duration: "1m", target: 0 },
  ],
  thresholds: {
    http_req_duration: ["p(95)<500"],
    http_req_failed: ["rate<0.01"],
  },
};

export default function () {
  const res = http.get("https://api.example.com/orders");
  check(res, { "status is 200": (r) => r.status === 200 });
  sleep(1);
}
```

## Reference Guide

Load detailed guidance based on context:

| Topic               | Reference                             | Load When                               |
| ------------------- | ------------------------------------- | --------------------------------------- |
| Logging             | `references/structured-logging.md`    | Pino, JSON logging                      |
| Metrics             | `references/prometheus-metrics.md`    | Counter, Histogram, Gauge               |
| Tracing             | `references/opentelemetry.md`         | OpenTelemetry, spans                    |
| Alerting            | `references/alerting-rules.md`        | Prometheus alerts                       |
| Dashboards          | `references/dashboards.md`            | RED/USE method, Grafana                 |
| Performance Testing | `references/performance-testing.md`   | Load testing, k6, Artillery, benchmarks |
| Profiling           | `references/application-profiling.md` | CPU/memory profiling, bottlenecks       |
| Capacity Planning   | `references/capacity-planning.md`     | Scaling, forecasting, budgets           |

## Rules

### Must Do

- Emit structured JSON logs with request/trace correlation IDs.
- Bound metric label cardinality (never put raw user IDs, emails, or unbounded URLs in Prometheus labels).
- Choose appropriate metric types (`Counter`, `Gauge`, `Histogram`).
- Track both technical golden signals (RED/USE) and key business metrics.
- Pair alerts with clear severity levels, sustained `for:` windows, and remediation context.

### Must Not Do

- Log passwords, tokens, API keys, or unredacted PII.
- Page on every transient single-request error (causes alert fatigue).
- Format log messages via unstructured string interpolation instead of structured fields.
- Omit trace/request correlation IDs across service calls.

## Output

1. Application instrumentation code (structured logging, metrics, and/or OpenTelemetry spans).
2. Collector/scrape configuration and dashboard panel queries (RED/USE).
3. Alerting rules with severity thresholds and runbook annotations.
4. Load-test, profiling, or capacity-planning scripts and findings when applicable.
