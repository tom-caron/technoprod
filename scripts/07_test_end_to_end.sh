#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AKS_NAME" \
  --overwrite-existing >/dev/null

INGRESS_IP=$(kubectl get svc ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

if [ -z "$INGRESS_IP" ]; then
  echo "Ingress public IP is not ready yet." >&2
  kubectl get svc -n ingress-nginx
  exit 1
fi

echo "Testing health endpoint..."
curl -i "http://${INGRESS_IP}/api/health"

echo "Creating order..."
curl -i -X POST "http://${INGRESS_IP}/api/commandes" \
  -H "Content-Type: application/json" \
  -d '{"client_id":"C-001","montant":129.90}'

echo "Now verify Service Bus metrics, Function logs and SQL table contents."
