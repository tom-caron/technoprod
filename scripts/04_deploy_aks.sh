#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

ACR_LOGIN_SERVER=$(az acr show --name "$ACR_NAME" --query loginServer -o tsv)
export ACR_LOGIN_SERVER
export IMAGE_TAG

az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AKS_NAME" \
  --overwrite-existing

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx >/dev/null 2>&1 || true
helm repo update
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace

kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/01-configmap.yaml

: "${SERVICE_BUS_CONNECTION_STRING:?SERVICE_BUS_CONNECTION_STRING is required}"
: "${SQL_CONNECTION_STRING:?SQL_CONNECTION_STRING is required}"
: "${SQL_ADMIN_PASSWORD:?SQL_ADMIN_PASSWORD is required}"

kubectl create secret generic techshop-secrets \
  --namespace production \
  --from-literal=DB_PASSWORD="$SQL_ADMIN_PASSWORD" \
  --from-literal=SERVICE_BUS_CONNECTION_STRING="$SERVICE_BUS_CONNECTION_STRING" \
  --from-literal=SQL_CONNECTION_STRING="$SQL_CONNECTION_STRING" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f k8s/03-redis.yaml

mkdir -p k8s/rendered
envsubst < k8s/04-api.yaml > k8s/rendered/04-api.yaml
envsubst < k8s/05-frontend.yaml > k8s/rendered/05-frontend.yaml

kubectl apply -f k8s/rendered/04-api.yaml
kubectl apply -f k8s/rendered/05-frontend.yaml
kubectl apply -f k8s/06-ingress.yaml

kubectl rollout status deployment/techshop-api -n production
kubectl rollout status deployment/techshop-frontend -n production
kubectl get pods -n production
kubectl get ingress -n production
kubectl get svc -n ingress-nginx
