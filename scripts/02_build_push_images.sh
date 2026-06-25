#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

ACR_LOGIN_SERVER=$(az acr show --name "$ACR_NAME" --query loginServer -o tsv)
export ACR_LOGIN_SERVER

az acr login --name "$ACR_NAME"

docker build -t "$ACR_LOGIN_SERVER/techshop-api:$IMAGE_TAG" apps/api
docker build -t "$ACR_LOGIN_SERVER/techshop-frontend:$IMAGE_TAG" apps/frontend

docker push "$ACR_LOGIN_SERVER/techshop-api:$IMAGE_TAG"
docker push "$ACR_LOGIN_SERVER/techshop-frontend:$IMAGE_TAG"

echo "Images pushed with semantic tag: $IMAGE_TAG"
az acr repository list --name "$ACR_NAME" --output table
