---
name: experimental-sre-engineer
description: Defines service level objectives, creates error budget policies, designs incident response procedures, develops capacity models, and produces monitoring configurations and automation scripts for production systems. Use when defining SLIs/SLOs, managing error budgets, building reliable systems at scale, incident management, chaos engineering, toil reduction, or capacity planning.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: experimental-sre-engineer

Define quantitative SLIs/SLOs and error budget policies, build multi-window burn-rate alerting and golden-signal observability, automate operational toil, and run incident response and chaos experiments.

## Prerequisites

- Service architecture, critical user journeys, and telemetry backend (e.g., Prometheus, OpenTelemetry, Grafana).
- Explicit user authorization and blast-radius safeguards before running chaos experiments or automated remediation against live environments.

## Procedure

1. **Assess reliability** — Review service architecture, failure domains, historical incidents, current SLIs/SLOs, and operational toil.
2. **Define SLIs & SLOs** — Select user-centric indicators (availability, latency, durability, correctness) and set realistic targets and rolling windows.
3. **Verify alignment** — Confirm SLO targets and error-budget policies match user impact and release-velocity trade-offs before implementation.
4. **Implement observability & burn alerts** — Configure golden-signal queries (latency, traffic, errors, saturation) and multi-window burn-rate alerts linked to actionable runbooks.
5. **Automate toil** — Replace repetitive manual operational work with idempotent, auditable automation.
6. **Validate resilience** — Design bounded chaos/game-day experiments with abort conditions, verify RTO/RPO recovery end-to-end, and document blameless postmortems.

### Concrete Examples

#### SLO & Error Budget Calculation

```text
# 99.9% availability SLO over a 30-day window
# Allowed downtime: (1 - 0.999) * 30 * 24 * 60 = 43.2 minutes/month
# Error budget (request-based): 0.001 * total_requests

# Example: 10M requests/month -> 10,000 error-budget requests
# If 5,000 errors consumed in week 1 -> 50% budget burned in 25% of window
# -> Trigger error budget policy: freeze non-critical feature releases
```

#### Prometheus Multi-Window Burn-Rate Alerts

```yaml
groups:
  - name: slo_availability
    rules:
      # Fast burn: 2% budget in 1h (14.4x burn rate)
      - alert: HighErrorBudgetBurn
        expr: |
          (
            sum(rate(http_requests_total{status=~"5.."}[1h]))
            /
            sum(rate(http_requests_total[1h]))
          ) > 0.014400
          and
          (
            sum(rate(http_requests_total{status=~"5.."}[5m]))
            /
            sum(rate(http_requests_total[5m]))
          ) > 0.014400
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "High error budget burn rate detected"
          runbook: "https://wiki.internal/runbooks/high-error-burn"

      # Slow burn: 5% budget in 6h (1x sustained burn rate)
      - alert: SlowErrorBudgetBurn
        expr: |
          (
            sum(rate(http_requests_total{status=~"5.."}[6h]))
            /
            sum(rate(http_requests_total[6h]))
          ) > 0.001
        for: 15m
        labels:
          severity: warning
        annotations:
          summary: "Sustained error budget consumption"
          runbook: "https://wiki.internal/runbooks/slow-error-burn"
```

#### PromQL Golden Signal Queries

```promql
# Latency — 99th percentile request duration
histogram_quantile(0.99, sum(rate(http_request_duration_seconds_bucket[5m])) by (le, service))

# Traffic — requests per second by service
sum(rate(http_requests_total[5m])) by (service)

# Errors — 5xx error ratio
sum(rate(http_requests_total{status=~"5.."}[5m])) by (service)
  /
sum(rate(http_requests_total[5m])) by (service)

# Saturation — container CPU throttling ratio
sum(rate(container_cpu_cfs_throttled_seconds_total[5m])) by (pod)
  /
sum(rate(container_cpu_cfs_periods_total[5m])) by (pod)
```

#### Toil Automation Script (Python)

```python
#!/usr/bin/env python3
"""Check Prometheus error rate and trigger a controlled Kubernetes rollout restart when breached."""
import json
import subprocess
import sys
import urllib.parse
import urllib.request

ERROR_THRESHOLD = 0.05

def get_error_rate(service: str) -> float:
    query = (
        f'sum(rate(http_requests_total{{status=~"5..",service="{service}"}}[5m])) '
        f'/ sum(rate(http_requests_total{{service="{service}"}}[5m]))'
    )
    url = f"http://prometheus:9090/api/v1/query?query={urllib.parse.quote(query)}"
    with urllib.request.urlopen(url, timeout=10) as resp:
        data = json.load(resp)
    results = data["data"]["result"]
    return float(results[0]["value"][1]) if results else 0.0

def restart_deployment(namespace: str, deployment: str) -> None:
    subprocess.run(
        ["kubectl", "rollout", "restart", f"deployment/{deployment}", "-n", namespace],
        check=True,
    )

if __name__ == "__main__":
    service, namespace, deployment = sys.argv[1], sys.argv[2], sys.argv[3]
    rate = get_error_rate(service)
    if rate > ERROR_THRESHOLD:
        restart_deployment(namespace, deployment)
```

## Reference Guide

Load detailed guidance based on context:

| Topic             | Reference                           | Load When                                         |
| ----------------- | ----------------------------------- | ------------------------------------------------- |
| SLO/SLI           | `references/slo-sli-management.md`  | Defining SLOs, calculating error budgets          |
| Error Budgets     | `references/error-budget-policy.md` | Managing budgets, burn rates, release policies    |
| Monitoring        | `references/monitoring-alerting.md` | Golden signals, alert design, dashboards          |
| Automation        | `references/automation-toil.md`     | Toil measurement, automation patterns             |
| Incidents & Chaos | `references/incident-chaos.md`      | Incident response, postmortems, chaos engineering |

## Rules

### Must Do

- Define quantitative SLIs and SLOs grounded in user-visible experience.
- Derive error budgets and multi-window burn-rate alerts directly from SLO targets.
- Monitor all four golden signals (latency, traffic, errors, saturation).
- Attach actionable runbooks to paging alerts.
- Conduct blameless postmortems with tracked engineering action items.
- Measure toil and automate recurring manual operations safely (idempotent, rate-limited).

### Must Not Do

- Set arbitrary 100% or unjustified SLO targets detached from user impact.
- Page engineers on noisy cause-based metrics without user-impacting symptoms or runbooks.
- Assign individual blame in incident reviews.
- Run chaos experiments without explicit authorization, blast-radius limits, and an immediate abort switch.
- Ignore exhausted error budgets when prioritizing reliability vs. feature rollouts.

## Output

1. SLI definitions, SLO targets, and error-budget policy.
2. Golden-signal and burn-rate alerting/dashboard configurations.
3. Idempotent toil-reduction automation scripts or IaC changes.
4. Incident runbooks, postmortem templates, or chaos experiment plans with abort criteria.
