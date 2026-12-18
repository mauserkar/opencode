---
name: kubernetes-specialist
description: Use when deploying or managing Kubernetes workloads. Invoke to create deployment manifests, configure pod security policies, set up service accounts, define network isolation rules, debug pod crashes, analyze resource limits, inspect container logs, or right-size workloads. Use for Helm charts, RBAC policies, NetworkPolicies, storage configuration, performance optimization, GitOps pipelines, and multi-cluster management.
license: MIT
metadata:
  version: "1.1.2"
---

# Skill: kubernetes-specialist

Author, harden, troubleshoot, and operate declarative Kubernetes workloads, Helm charts, RBAC, NetworkPolicies, storage, service meshes, and GitOps pipelines.

## Prerequisites

- Target Kubernetes version/distribution, workload requirements, and packaging approach (raw YAML, Kustomize, Helm, or GitOps via ArgoCD/Flux).
- `kubectl` and `helm` configured against the target cluster when validating live rollouts or debugging pods.

## Procedure

1. **Analyze requirements** — Determine workload statefulness, scaling profile, network exposure, storage needs, and security constraints.
2. **Design architecture** — Select appropriate controllers (`Deployment`, `StatefulSet`, `DaemonSet`, `Job`/`CronJob`), Services/Ingress/Gateway, and CSI storage classes.
3. **Implement manifests** — Write declarative YAML/Helm templates with pinned image tags, CPU/memory requests and limits, and liveness/readiness/startup probes.
4. **Secure** — Apply dedicated `ServiceAccount`s, least-privilege RBAC, Pod Security Standards (`runAsNonRoot`, `readOnlyRootFilesystem`, dropped capabilities), and default-deny `NetworkPolicy` rules.
5. **Validate** — Lint/dry-run manifests (`kubectl apply --dry-run=server`, `helm lint`) and verify rollout health (`kubectl rollout status`, `kubectl describe pod`, `kubectl logs`); roll back with `kubectl rollout undo` if unhealthy.

### Common YAML Patterns

#### Hardened Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  namespace: my-namespace
  labels:
    app: my-app
    version: "1.2.3"
spec:
  replicas: 3
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
        version: "1.2.3"
    spec:
      serviceAccountName: my-app-sa
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        fsGroup: 2000
      containers:
        - name: my-app
          image: my-registry/my-app:1.2.3
          ports:
            - containerPort: 8080
          resources:
            requests:
              cpu: "100m"
              memory: "128Mi"
            limits:
              cpu: "500m"
              memory: "512Mi"
          livenessProbe:
            httpGet:
              path: /healthz
              port: 8080
            initialDelaySeconds: 15
            periodSeconds: 20
          readinessProbe:
            httpGet:
              path: /ready
              port: 8080
            initialDelaySeconds: 5
            periodSeconds: 10
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          envFrom:
            - secretRef:
                name: my-app-secret
```

#### Least-Privilege RBAC

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-app-sa
  namespace: my-namespace
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: my-app-role
  namespace: my-namespace
rules:
  - apiGroups: [""]
    resources: ["configmaps"]
    verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: my-app-rolebinding
  namespace: my-namespace
subjects:
  - kind: ServiceAccount
    name: my-app-sa
    namespace: my-namespace
roleRef:
  kind: Role
  name: my-app-role
  apiGroup: rbac.authorization.k8s.io
```

#### NetworkPolicy (Default-Deny + Explicit Allow)

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
  namespace: my-namespace
spec:
  podSelector: {}
  policyTypes: ["Ingress", "Egress"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-my-app
  namespace: my-namespace
spec:
  podSelector:
    matchLabels:
      app: my-app
  policyTypes: ["Ingress"]
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: frontend
      ports:
        - protocol: TCP
          port: 8080
```

#### Validation Commands

```bash
kubectl rollout status deployment/my-app -n my-namespace
kubectl get pods -n my-namespace -w
kubectl describe pod <pod-name> -n my-namespace
kubectl logs <pod-name> -n my-namespace --previous
kubectl top pods -n my-namespace
kubectl auth can-i --list --as=system:serviceaccount:my-namespace:my-app-sa
kubectl rollout undo deployment/my-app -n my-namespace
```

## Reference Guide

Load detailed guidance based on context:

| Topic             | Reference                         | Load When                                                        |
| ----------------- | --------------------------------- | ---------------------------------------------------------------- |
| Workloads         | `references/workloads.md`         | Deployments, StatefulSets, DaemonSets, Jobs, CronJobs            |
| Networking        | `references/networking.md`        | Services, Ingress, NetworkPolicies, DNS                          |
| Configuration     | `references/configuration.md`     | ConfigMaps, Secrets, environment variables                       |
| Storage           | `references/storage.md`           | PV, PVC, StorageClasses, CSI drivers                             |
| Helm Charts       | `references/helm-charts.md`       | Chart structure, values, templates, hooks, testing, repositories |
| Troubleshooting   | `references/troubleshooting.md`   | `kubectl debug`, logs, events, common issues                     |
| Custom Operators  | `references/custom-operators.md`  | CRD, Operator SDK, controller-runtime, reconciliation            |
| Service Mesh      | `references/service-mesh.md`      | Istio, Linkerd, traffic management, mTLS, canary                 |
| GitOps            | `references/gitops.md`            | ArgoCD, Flux, progressive delivery, sealed secrets               |
| Cost Optimization | `references/cost-optimization.md` | VPA, HPA tuning, spot instances, quotas, right-sizing            |
| Multi-Cluster     | `references/multi-cluster.md`     | Cluster API, federation, cross-cluster networking, DR            |

## Rules

### Must Do

- Author declarative manifests/charts rather than relying on imperative cluster mutations.
- Define CPU and memory requests and limits on every container.
- Configure readiness and liveness probes on long-running workloads.
- Reference sensitive values from Kubernetes `Secret`s or external secret stores.
- Use dedicated `ServiceAccount`s with least-privilege `Role`/`RoleBinding` rules.
- Segment pod traffic with `NetworkPolicy` resources and namespace isolation.
- Apply consistent Kubernetes labels (`app.kubernetes.io/*` or project standard).

### Must Not Do

- Deploy workloads without resource limits or health probes.
- Place credentials or tokens in `ConfigMap`s or plaintext manifest literals.
- Run application pods under the `default` `ServiceAccount`.
- Leave namespaces open without network policy controls in multi-tenant clusters.
- Run containers as `root` or with `allowPrivilegeEscalation: true` without explicit justification.
- Use mutable `:latest` image tags in production manifests.
- Expose internal ports or cluster services publicly without ingress/auth controls.

## Output

1. Complete declarative Kubernetes YAML manifests or Helm chart templates.
2. Least-privilege RBAC (`ServiceAccount`, `Role`, `RoleBinding`) definitions.
3. `NetworkPolicy` rules for ingress/egress isolation.
4. Rollout validation commands and a brief summary of security and reliability choices.
