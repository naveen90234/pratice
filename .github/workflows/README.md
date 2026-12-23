# GitHub Actions CI/CD Setup

## Secrets Required

Go to: https://github.com/naveen90234/pratice/settings/secrets/actions

Add these secrets:

| Secret Name | Value | Used For |
|---|---|---|
| `GITHUB_TOKEN` | Auto-provided by GitHub | Push to GHCR, commit values.yaml |

> `GITHUB_TOKEN` is automatically available in all workflows — no manual setup needed.

## How the Pipeline Works

```
git push (src/ changed)
        │
        ▼
┌─────────────────────────────┐
│  Job 1: detect-changes      │
│  → find which services      │
│    changed in this commit   │
└────────────┬────────────────┘
             │
             ▼
┌─────────────────────────────┐
│  Job 2: build-scan-push     │  ← runs in parallel per service
│  → docker build             │
│  → trivy scan (CRITICAL)    │
│  → push to GHCR             │
└────────────┬────────────────┘
             │
             ▼
┌─────────────────────────────┐
│  Job 3: update-helm-values  │
│  → update image tag in      │
│    helm-chart/values.yaml   │
│  → git commit + push        │
└────────────┬────────────────┘
             │
             ▼
┌─────────────────────────────┐
│  ArgoCD (in kind cluster)   │
│  → detects values.yaml      │
│    changed in GitHub        │
│  → auto-syncs to cluster    │
└─────────────────────────────┘
```

## Image Registry

Images are pushed to GHCR (free, no AWS needed):
```
ghcr.io/naveen90234/frontend:42
ghcr.io/naveen90234/cartservice:42
...
```

## Trivy Scan Reports

Download from: Actions tab → your run → Artifacts → trivy-report-<service>

## Local Equivalent vs AWS

| AWS (Production) | Local (Practice) |
|---|---|
| Amazon ECR | GHCR (GitHub Container Registry) |
| AWS ECR Image Scan | Trivy (open-source, identical coverage) |
| Jenkins | GitHub Actions |
| AWS EKS | kind cluster |
| Karpenter (node scaling) | HPA (pod scaling) only |
| AWS Load Balancer Controller | NGINX Gateway Fabric |
| AWS Managed Prometheus | kube-prometheus-stack (Helm) |
| AWS OpenSearch | ELK Stack (Helm) |
