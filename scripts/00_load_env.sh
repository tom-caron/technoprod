#!/usr/bin/env bash
set -euo pipefail

if [ ! -f .env ]; then
  echo "Missing .env. Copy .env.example to .env and fill values." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env
set +a

: "${RESOURCE_GROUP:?RESOURCE_GROUP is required}"
: "${LOCATION:?LOCATION is required}"
: "${ACR_NAME:?ACR_NAME is required}"
: "${AKS_NAME:?AKS_NAME is required}"
: "${IMAGE_TAG:?IMAGE_TAG is required}"
