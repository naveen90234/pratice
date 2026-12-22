#!/bin/bash
# ══════════════════════════════════════════════════════════════
#  Full Local Setup: Helm + ArgoCD + E-Commerce on kind
# ══════════════════════════════════════════════════════════════
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info()    { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# ──────────────────────────────────────────────────────────────
# Step 0 — Verify cluster is reachable
# ──────────────────────────────────────────────────────────────
info "Checking kind cluster..."
kubectl cluster-info --context kind-practice 2>/dev/null \
  || error "kind cluster 'practice' not reachable. Run: kind create cluster --name practice"
info "Cluster OK ✓"

# ──────────────────────────────────────────────────────────────
# Step 1 — Install Helm (if missing)
# ──────────────────────────────────────────────────────────────
if ! command -v helm &>/dev/null; then
  info "Installing Helm..."
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
else
  info "Helm already installed: $(helm version --short) ✓"
fi

# ──────────────────────────────────────────────────────────────
# Step 2 — Install ArgoCD
# ──────────────────────────────────────────────────────────────
info "Creating argocd namespace..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

info "Installing ArgoCD..."
kubectl apply -n argocd \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

info "Waiting for ArgoCD pods to be ready (up to 3 minutes)..."
kubectl wait --for=condition=Ready pods --all -n argocd --timeout=180s

# ──────────────────────────────────────────────────────────────
# Step 3 — Install ArgoCD CLI (if missing)
# ──────────────────────────────────────────────────────────────
if ! command -v argocd &>/dev/null; then
  info "Installing ArgoCD CLI..."
  ARGOCD_VERSION=$(curl -s https://api.github.com/repos/argoproj/argo-cd/releases/latest \
    | grep '"tag_name"' | sed 's/.*"tag_name": "\(.*\)".*/\1/')
  curl -sSL -o /usr/local/bin/argocd \
    "https://github.com/argoproj/argo-cd/releases/download/${ARGOCD_VERSION}/argocd-linux-amd64"
  chmod +x /usr/local/bin/argocd
  info "ArgoCD CLI installed ✓"
else
  info "ArgoCD CLI already installed ✓"
fi

# ──────────────────────────────────────────────────────────────
# Step 4 — Lint the Helm chart
# ──────────────────────────────────────────────────────────────
CHART_DIR="$(dirname "$0")/helm-chart/ecommerce"
info "Linting Helm chart..."
helm lint "$CHART_DIR" && info "Helm lint passed ✓"

# ──────────────────────────────────────────────────────────────
# Step 5 — Deploy directly with Helm (bypasses Git requirement)
# ──────────────────────────────────────────────────────────────
info "Creating ecommerce namespace..."
kubectl create namespace ecommerce --dry-run=client -o yaml | kubectl apply -f -

info "Deploying ecommerce app via Helm..."
helm upgrade --install ecommerce "$CHART_DIR" \
  --namespace ecommerce \
  --wait \
  --timeout 5m

info "Helm deployment complete ✓"

# ──────────────────────────────────────────────────────────────
# Step 6 — Get ArgoCD admin password and show UI access info
# ──────────────────────────────────────────────────────────────
ARGOCD_PASS=$(kubectl get secret argocd-initial-admin-secret \
  -n argocd -o jsonpath="{.data.password}" | base64 -d)

echo ""
echo "════════════════════════════════════════════════════"
echo -e "${GREEN}  SETUP COMPLETE! 🎉${NC}"
echo "════════════════════════════════════════════════════"
echo ""
echo "  ► ArgoCD UI"
echo "    Port-forward:  kubectl port-forward svc/argocd-server -n argocd 8080:443"
echo "    URL:           https://localhost:8080"
echo "    Username:      admin"
echo "    Password:      $ARGOCD_PASS"
echo ""
echo "  ► E-Commerce App (frontend)"
echo "    Port-forward:  kubectl port-forward svc/frontend -n ecommerce 8888:80"
echo "    URL:           http://localhost:8888"
echo ""
echo "  ► Check all pods:"
echo "    kubectl get pods -n ecommerce"
echo ""
echo "  ► To register app in ArgoCD (after pushing to GitHub):"
echo "    Edit argocd/application.yaml → set your repoURL"
echo "    Then: kubectl apply -f argocd/application.yaml"
echo "════════════════════════════════════════════════════"
