#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

az group create --name "$RESOURCE_GROUP" --location "$LOCATION"

az acr create --resource-group "$RESOURCE_GROUP" --name "$ACR_NAME" --sku Basic --admin-enabled false

az aks create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AKS_NAME" \
  --node-count 2 \
  --node-vm-size Standard_D2s_v3 \
  --attach-acr "$ACR_NAME" \
  --generate-ssh-keys

az sql server create \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --name "$SQL_SERVER" \
  --admin-user "$SQL_ADMIN_USER" \
  --admin-password "$SQL_ADMIN_PASSWORD"

az sql server firewall-rule create \
  --resource-group "$RESOURCE_GROUP" \
  --server "$SQL_SERVER" \
  --name AllowAzureServices \
  --start-ip-address 0.0.0.0 \
  --end-ip-address 0.0.0.0

az sql db create \
  --resource-group "$RESOURCE_GROUP" \
  --server "$SQL_SERVER" \
  --name "$SQL_DATABASE" \
  --edition GeneralPurpose \
  --compute-model Serverless \
  --family Gen5 \
  --capacity 1 \
  --auto-pause-delay 60

az servicebus namespace create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$SERVICE_BUS_NAMESPACE" \
  --location "$LOCATION" \
  --sku Standard

az servicebus queue create \
  --resource-group "$RESOURCE_GROUP" \
  --namespace-name "$SERVICE_BUS_NAMESPACE" \
  --name "$SERVICE_BUS_QUEUE"

az storage account create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$ADLS_ACCOUNT" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --hns true

az storage fs create --account-name "$ADLS_ACCOUNT" --name "$ADLS_FILESYSTEM" --auth-mode login || true
az storage fs directory create --account-name "$ADLS_ACCOUNT" --file-system "$ADLS_FILESYSTEM" --name raw/commandes --auth-mode login || true
az storage fs directory create --account-name "$ADLS_ACCOUNT" --file-system "$ADLS_FILESYSTEM" --name processed/commandes --auth-mode login || true

az datafactory create --resource-group "$RESOURCE_GROUP" --factory-name "$ADF_NAME" --location "$LOCATION"

echo "Resources created. Now run scripts/02_build_push_images.sh"
