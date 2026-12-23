#!/bin/bash
# ══════════════════════════════════════════════════════════════
#  Stage 4: Prometheus + Grafana
#  Local alternative to: AWS Managed Prometheus / CloudWatch
# ══════════════════════════════════════════════════════════════
set -euo pipefail

GREEN='\033[0;32m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC} $*"; }

info "Adding Prometheus Helm repo..."
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

info "Installing kube-prometheus-stack (Prometheus + Grafana + Alertmanager)..."
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --set prometheus.prometheusSpec.scrapeInterval=15s \
  --set grafana.adminPassword=admin123 \
  --set grafana.service.type=ClusterIP \
  --set alertmanager.enabled=true \
  --set nodeExporter.enabled=true \
  --wait --timeout 5m

info "Applying ServiceMonitor for ecommerce namespace..."
kubectl apply -f servicemonitor.yaml

echo ""
echo "════════════════════════════════════"
echo -e "${GREEN}  Monitoring Stack Installed ✅${NC}"
echo "════════════════════════════════════"
echo ""
echo "  ► Grafana:"
echo "    kubectl port-forward svc/monitoring-grafana -n monitoring 3000:80"
echo "    URL: http://localhost:3000"
echo "    User: admin  Password: admin123"
echo ""
echo "  ► Prometheus:"
echo "    kubectl port-forward svc/monitoring-kube-prometheus-prometheus -n monitoring 9090:9090"
echo "    URL: http://localhost:9090"
echo ""
echo "  ► Alertmanager:"
echo "    kubectl port-forward svc/monitoring-kube-prometheus-alertmanager -n monitoring 9093:9093"
echo "    URL: http://localhost:9093"
echo "════════════════════════════════════"
