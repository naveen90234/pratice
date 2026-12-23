#!/bin/bash
# ══════════════════════════════════════════════════════════════
#  Stage 6: Kubernetes Gateway API
#  Local alternative to: AWS Load Balancer Controller
#
#  AWS uses:  Gateway API + AWS LBC (cloud LoadBalancer)
#  Local uses: Gateway API + NGINX Gateway Fabric (NodePort)
# ══════════════════════════════════════════════════════════════
set -euo pipefail

GREEN='\033[0;32m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC} $*"; }

info "Installing Gateway API CRDs..."
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml

info "Installing NGINX Gateway Fabric..."
helm install ngf oci://ghcr.io/nginxinc/charts/nginx-gateway-fabric \
  --namespace nginx-gateway \
  --create-namespace \
  --set service.type=NodePort \
  --set service.nodePorts.http=31080 \
  --wait --timeout 3m

info "Applying GatewayClass + Gateway + HTTPRoute..."
kubectl apply -f gateway.yaml

echo ""
echo "════════════════════════════════════"
echo -e "${GREEN}  Gateway API Installed ✅${NC}"
echo "════════════════════════════════════"
echo ""
echo "  Frontend now accessible at: http://localhost:31080"
echo "  (via Gateway API → HTTPRoute → frontend service)"
echo ""
echo "  Check:"
echo "    kubectl get gateway -n ecommerce"
echo "    kubectl get httproute -n ecommerce"
echo "════════════════════════════════════"
