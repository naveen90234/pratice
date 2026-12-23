#!/bin/bash
# ══════════════════════════════════════════════════════════════
#  Stage 5: ELK Stack — Centralized Logging
#  Local alternative to: AWS OpenSearch / CloudWatch Logs
#
#  Stack:
#  - Elasticsearch  (log storage + search)
#  - Kibana         (log visualization UI)
#  - Filebeat       (ships pod logs → Elasticsearch)
# ══════════════════════════════════════════════════════════════
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { echo -e "${GREEN}[INFO]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }

info "Adding Elastic Helm repo..."
helm repo add elastic https://helm.elastic.co
helm repo update

# ── Elasticsearch ──────────────────────────────────────────
info "Installing Elasticsearch (single node for local)..."
helm upgrade --install elasticsearch elastic/elasticsearch \
  --namespace logging \
  --create-namespace \
  --set replicas=1 \
  --set minimumMasterNodes=1 \
  --set resources.requests.cpu=200m \
  --set resources.requests.memory=512Mi \
  --set resources.limits.cpu=500m \
  --set resources.limits.memory=1Gi \
  --set persistence.enabled=false \
  --set esJavaOpts="-Xmx256m -Xms256m" \
  --set secret.password=elastic123 \
  --wait --timeout 5m

# ── Kibana ─────────────────────────────────────────────────
info "Installing Kibana..."
helm upgrade --install kibana elastic/kibana \
  --namespace logging \
  --set elasticsearchHosts="http://elasticsearch-master:9200" \
  --set resources.requests.cpu=100m \
  --set resources.requests.memory=256Mi \
  --wait --timeout 5m

# ── Filebeat (DaemonSet — runs on every node) ──────────────
info "Installing Filebeat DaemonSet..."
helm upgrade --install filebeat elastic/filebeat \
  --namespace logging \
  --set daemonset.hostNetworking=true \
  --set filebeatConfig."filebeat\.yml"="
filebeat.inputs:
- type: container
  paths:
    - /var/log/containers/*.log
  processors:
  - add_kubernetes_metadata:
      host: \${NODE_NAME}
      matchers:
      - logs_path:
          logs_path: /var/log/containers/

output.elasticsearch:
  hosts: ['http://elasticsearch-master:9200']
  username: elastic
  password: elastic123
  index: 'filebeat-%{[agent.version]}-%{+yyyy.MM.dd}'

setup.kibana:
  host: 'http://kibana-kibana:5601'
" \
  --wait --timeout 3m

echo ""
echo "════════════════════════════════════"
echo -e "${GREEN}  ELK Stack Installed ✅${NC}"
echo "════════════════════════════════════"
echo ""
echo "  ► Kibana UI:"
echo "    kubectl port-forward svc/kibana-kibana -n logging 5601:5601"
echo "    URL: http://localhost:5601"
echo "    User: elastic  Password: elastic123"
echo ""
echo "  ► Elasticsearch:"
echo "    kubectl port-forward svc/elasticsearch-master -n logging 9200:9200"
echo "    URL: http://localhost:9200"
echo ""
echo "  ► Check all logs flowing:"
echo "    kubectl get pods -n logging"
echo "    kubectl logs -n logging -l app=filebeat --tail=20"
echo "════════════════════════════════════"
warn "First time: In Kibana → Stack Management → Index Patterns → Create 'filebeat-*'"
