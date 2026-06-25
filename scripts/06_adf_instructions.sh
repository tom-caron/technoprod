#!/usr/bin/env bash
set -euo pipefail
source scripts/00_load_env.sh

cat <<MSG
ADF resources are provided as JSON templates in the adf/ directory.
Recommended TP workflow:

1. Open Azure Data Factory Studio for: $ADF_NAME
2. Create or import linked services:
   - adf/linkedService/LS_AzureSqlDatabase.json
   - adf/linkedService/LS_ADLSGen2.json
3. Create datasets:
   - adf/dataset/DS_SQL_Commandes.json
   - adf/dataset/DS_ADLS_Commandes_Parquet.json
4. Create data flow:
   - adf/dataflow/DF_CommandesPremium.json
5. Create pipeline:
   - adf/pipeline/PL_Commandes_Quotidien.json
6. Create trigger:
   - adf/trigger/TRG_Horaire_Commandes.json
7. Run the pipeline manually once and capture:
   - status Succeeded
   - Parquet file in processed/commandes/

Important: use secure authentication for the SQL linked service. Do not paste secrets in Git.
MSG
