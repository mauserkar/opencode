---
name: devops-engineer
description: Creates Dockerfiles, configures CI/CD pipelines, writes Kubernetes manifests, and generates Terraform/Pulumi infrastructure templates. Handles deployment automation, GitOps configuration, incident response runbooks, and internal developer platform tooling. Use when setting up CI/CD pipelines, containerizing applications, managing infrastructure as code, deploying to Kubernetes clusters, configuring cloud platforms, automating releases, or responding to production incidents. Invoke for pipelines, Docker, Kubernetes, GitOps, Terraform, GitHub Actions, on-call, or platform engineering.
license: MIT
metadata:
  version: "1.2.0"
---

# Skill: devops-engineer

Build and operate CI/CD pipelines, containerized workloads, infrastructure as code, progressive deployments, and incident response automation across build, deploy, and operations lifecycles.

## Prerequisites

- Target application stack, CI/CD platform (GitHub Actions, GitLab CI, Jenkins), and deployment target (Docker, Kubernetes, cloud provider).
- Explicit user confirmation before running any deployment or state-mutating command against production or customer-facing environments.

## Procedure

1. **Assess** — Review application architecture, target environments, secrets strategy, and operational requirements.
2. **Design** — Define pipeline stages, containerization layout, and deployment/rollback strategy (rolling, blue-green, canary).
3. **Implement** — Author IaC templates, multi-stage Dockerfiles, Kubernetes manifests, and CI/CD workflow files.
4. **Validate** — Run `terraform plan`, lint configurations, scan container images, and execute unit/integration tests; confirm no unintended destructive changes.
5. **Plan rollout** — Determine the target environment and prepare the deployment summary, rollback command, and post-deploy verification checks.
6. **Approve and deploy** — If the target is production or customer-facing, present the deployment summary and rollback plan and ask for explicit user approval; execute deployment commands only after confirmation, and run post-deployment smoke tests.
7. **Monitor** — Configure health probes, observability metrics, and alerts; confirm the rollback procedure is documented and ready.

### Examples

#### Minimal GitHub Actions Pipeline

```yaml
name: CI
on:
  push:
    branches: [main]
jobs:
  build-test-push:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build image
        run: docker build -t myapp:${{ github.sha }} .
      - name: Run tests
        run: docker run --rm myapp:${{ github.sha }} pytest
      - name: Scan image
        uses: aquasecurity/trivy-action@master
        with:
          image-ref: myapp:${{ github.sha }}
      - name: Push to registry
        run: |
          docker tag myapp:${{ github.sha }} ghcr.io/org/myapp:${{ github.sha }}
          docker push ghcr.io/org/myapp:${{ github.sha }}
```

#### Multi-Stage Dockerfile

```dockerfile
FROM python:3.12-slim AS builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

FROM python:3.12-slim
WORKDIR /app
RUN useradd --create-home --uid 10001 appuser
COPY --from=builder /usr/local/lib/python3.12/site-packages /usr/local/lib/python3.12/site-packages
COPY . .
USER appuser
HEALTHCHECK --interval=30s --timeout=5s CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health', timeout=3)" || exit 1
CMD ["python", "main.py"]
```

#### Kubernetes Rollback Procedure

```bash
# Roll back to previous deployment revision
kubectl rollout undo deployment/myapp -n production
kubectl rollout status deployment/myapp -n production

# Verify rollback succeeded
kubectl get pods -n production -l app=myapp
curl -f https://myapp.example.com/health
```

## Reference Guide

Load detailed guidance based on context:

| Topic          | Reference                             | Load When                                                                         |
| -------------- | ------------------------------------- | --------------------------------------------------------------------------------- |
| GitHub Actions | `references/github-actions.md`        | Setting up CI/CD pipelines, GitHub workflows                                      |
| GitLab CI/CD   | `references/gitlab-ci.md`             | Setting up GitLab pipelines, `.gitlab-ci.yml`, DAG/`needs`, environments, runners |
| Docker         | `references/docker-patterns.md`       | Containerizing applications, writing Dockerfiles                                  |
| Kubernetes     | `references/kubernetes.md`            | K8s deployments, services, ingress, pods                                          |
| Terraform      | `references/terraform-iac.md`         | Infrastructure as code, AWS/GCP provisioning                                      |
| Deployment     | `references/deployment-strategies.md` | Blue-green, canary, rolling updates, rollback                                     |
| Platform       | `references/platform-engineering.md`  | Self-service infra, developer portals, golden paths, Backstage                    |
| Release        | `references/release-automation.md`    | Artifact management, feature flags, multi-platform CI/CD                          |
| Incidents      | `references/incident-response.md`     | Production outages, on-call, MTTR, postmortems, runbooks                          |

## Rules

### Must Do

- Manage infrastructure declaratively as code (never rely on manual drift).
- Implement container health checks and readiness/liveness probes.
- Store secrets in dedicated secret managers rather than tracked files.
- Enable vulnerability and secret scanning in CI/CD pipelines.
- Document and verify rollback procedures before every deployment.
- Use GitOps workflows (ArgoCD, Flux) for Kubernetes delivery where applicable.

### Must Not Do

- Deploy to production without explicit user approval.
- Hardcode secrets in source code, Dockerfiles, or plaintext CI variables.
- Skip staging/pre-production validation.
- Omit CPU/memory resource requests and limits on containers.
- Use mutable `:latest` image tags in production.
- Ship without post-deployment health verification and monitoring.

## Output

1. CI/CD pipeline configuration.
2. Containerization files (`Dockerfile`, compose/build configuration).
3. Kubernetes manifests or Terraform/IaC definitions as applicable.
4. Deployment verification steps and rollback commands.
