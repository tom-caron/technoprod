#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

az storage account create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$FUNCTION_STORAGE" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 || true

az functionapp create \
  --resource-group "$RESOURCE_GROUP" \
  --consumption-plan-location "$LOCATION" \
  --runtime python \
  --runtime-version 3.11 \
  --functions-version 4 \
  --name "$FUNCTION_APP" \
  --storage-account "$FUNCTION_STORAGE" \
  --os-type Linux || true

az functionapp config appsettings set \
  --resource-group "$RESOURCE_GROUP" \
  --name "$FUNCTION_APP" \
  --settings \
    "ServiceBusConnection=$SERVICE_BUS_CONNECTION_STRING" \
    "SQL_CONNECTION_STRING=$SQL_CONNECTION_STRING"

pushd functions/order-trace-function >/dev/null
func azure functionapp publish "$FUNCTION_APP" --python
popd >/dev/null

echo "Function deployed. Check logs with:"
echo "az functionapp log tail --resource-group $RESOURCE_GROUP --name $FUNCTION_APP"
