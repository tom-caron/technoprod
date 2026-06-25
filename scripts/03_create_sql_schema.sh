#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

if ! command -v sqlcmd >/dev/null 2>&1; then
  echo "sqlcmd is required. Install mssql-tools or run sql/schema.sql from Azure Data Studio." >&2
  exit 1
fi

sqlcmd \
  -S "tcp:${SQL_SERVER}.database.windows.net,1433" \
  -d "$SQL_DATABASE" \
  -U "$SQL_ADMIN_USER" \
  -P "$SQL_ADMIN_PASSWORD" \
  -N \
  -i sql/schema.sql

echo "SQL schema created."
