# TechShop — Mini-projet Cloud-Native Azure

Ce dépôt fournit un rendu complet pour le mini-projet : conteneurisation, AKS, Azure SQL, Service Bus, Azure Functions, Azure Data Factory et Data Lake Storage Gen2.

> **Note importante d'alignement avec la grille** : le sujet mentionne une API NodeJS, mais la grille d'évaluation détaille explicitement une API **FastAPI** avec `python:3.11-slim`, `requirements.txt`, `/health` et port `8000`. Le dépôt est donc construit avec **FastAPI** afin de correspondre précisément aux critères de notation.

## Architecture

```text
Utilisateur
   │
   ▼
Azure Load Balancer public
   │
   ▼
NGINX Ingress Controller sur AKS
   ├── /        → Frontend React servi par Nginx
   └── /api     → API FastAPI
                    │
                    ├── Redis ClusterIP pour cache/session
                    ├── Azure Service Bus queue : commandes
                    │       │
                    │       ▼
                    │   Azure Function Service Bus Trigger
                    │       │
                    │       ▼
                    └── Azure SQL Database table dbo.commandes
                                │
                                ▼
                         Azure Data Factory
                                │
                                ▼
                    Azure Data Lake Storage Gen2
                    processed/commandes/*.parquet
```

## Structure du dépôt

```text
apps/
  api/                    API FastAPI + Dockerfile multi-stage sécurisé
  frontend/               Frontend React + Nginx + Dockerfile multi-stage
functions/
  order-trace-function/   Azure Function déclenchée par Service Bus
k8s/                      Manifestes Kubernetes production
scripts/                  Scripts Azure CLI / Bash de déploiement
sql/                      Schéma SQL de la table commandes
adf/                      Linked services, datasets, dataflow, pipeline et trigger ADF
.github/workflows/        Bonus CI/CD GitHub Actions
screenshots/              Liste des captures attendues pour le rapport
RAPPORT.md                Rapport prêt à compléter avec captures réelles
```

## Prérequis

- Azure CLI connecté : `az login`
- Docker
- kubectl
- Helm
- Azure Functions Core Tools v4
- sqlcmd ou Azure Data Studio pour exécuter `sql/schema.sql`
- Un abonnement Azure actif

## Déploiement rapide

```bash
cp .env.example .env
# Modifier .env avec des noms Azure uniques
set -a && source .env && set +a

bash scripts/01_create_resources.sh
bash scripts/02_build_push_images.sh
bash scripts/03_create_sql_schema.sh
bash scripts/04_deploy_aks.sh
bash scripts/05_deploy_function.sh
bash scripts/06_adf_instructions.sh
bash scripts/07_test_end_to_end.sh
```

## Endpoints attendus

Après récupération de l'IP publique de l'Ingress :

```bash
kubectl get svc -n ingress-nginx
curl http://<IP_PUBLIQUE>/
curl http://<IP_PUBLIQUE>/api/health
curl -X POST http://<IP_PUBLIQUE>/api/commandes \
  -H "Content-Type: application/json" \
  -d '{"client_id":"C-001","montant":129.90}'
```

## Sécurité et bonnes pratiques

- API exécutée avec un utilisateur non-root `USER 1001`.
- Healthcheck Docker et sondes Kubernetes `livenessProbe` / `readinessProbe`.
- Secrets injectés via `techshop-secrets`, jamais écrits en clair dans les manifestes versionnés.
- Tags Docker sémantiques (`v1.0.0`) au lieu de `latest`.
- Ingress unique pour limiter le nombre de LoadBalancers Azure.
- Namespace `production` pour isoler les ressources.
- Requests/limits définis pour éviter la consommation non contrôlée des ressources du cluster.
