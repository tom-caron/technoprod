# RAPPORT — Mini-Projet Final TechShop

## 1. Contexte et objectif

TechShop souhaite migrer son architecture e-commerce vers une architecture cloud-native capable de supporter des pics de charge, de séparer les responsabilités applicatives et de valoriser les données de commandes. Le projet met donc en place une architecture basée sur Docker, Kubernetes AKS, Azure SQL Database, Azure Service Bus, Azure Functions, Azure Data Factory et Azure Data Lake Storage Gen2.

> Point d'attention : le sujet initial mentionne une API NodeJS, mais la grille d'évaluation précise une API FastAPI. Pour répondre au barème, l'API fournie est développée avec FastAPI.

## 2. Architecture retenue

L'application est composée de :

- un frontend React servi par Nginx ;
- une API FastAPI conteneurisée ;
- Redis pour la gestion de cache/session ;
- Azure SQL Database pour la persistance ;
- Azure Service Bus pour le traitement asynchrone des commandes ;
- Azure Functions pour consommer les messages de commande et insérer une trace SQL ;
- Azure Data Factory pour transformer les commandes et les exporter dans Azure Data Lake Storage Gen2.

Le trafic public passe par un seul LoadBalancer Azure grâce à l'Ingress Controller NGINX. Les routes sont séparées ainsi : `/` vers le frontend et `/api` vers le backend.

## 3. Étape 1 — Conteneurisation Docker & ACR

### API FastAPI

Le Dockerfile de l'API est multi-stage : stage `builder` pour installer les dépendances dans un environnement virtuel, puis stage `runtime` pour copier uniquement le nécessaire. Le conteneur utilise un utilisateur non-root `1001`, un `HEALTHCHECK` sur `/health`, et un `.dockerignore` excluant `.git`, `.env`, `__pycache__`, `node_modules` et les fichiers temporaires.

Commandes :

```bash
bash scripts/02_build_push_images.sh
docker images | grep techshop-api
```

La taille visée de l'image API est inférieure à 200 Mo.

### Frontend React/Nginx

Le Dockerfile du frontend est multi-stage : Node Alpine génère le build React, puis Nginx Alpine sert les fichiers statiques depuis `/usr/share/nginx/html`.

### Azure Container Registry

```bash
az acr create --resource-group $RESOURCE_GROUP --name $ACR_NAME --sku Basic --admin-enabled false
az acr repository list --name $ACR_NAME --output table
```

Les images sont poussées avec le tag sémantique `v1.0.0`.

### Pourquoi éviter `latest` ?

Le tag `latest` est déconseillé en production car il rend les déploiements non déterministes. Deux déploiements utilisant `latest` peuvent pointer vers deux images différentes. Cela complique les rollbacks, la traçabilité des versions et la fiabilité des pipelines CI/CD. Un tag sémantique permet d'identifier précisément la version déployée.

## 4. Étape 2 — Orchestration avec AKS

Le cluster AKS est créé avec deux nœuds `Standard_D2s_v3` et attaché à l'ACR via `--attach-acr`, ce qui évite les erreurs `ImagePullBackOff` liées à l'authentification ACR.

```bash
az aks create \
  --resource-group $RESOURCE_GROUP \
  --name $AKS_NAME \
  --node-count 2 \
  --node-vm-size Standard_D2s_v3 \
  --attach-acr $ACR_NAME \
  --generate-ssh-keys

kubectl get nodes
```

Toutes les ressources applicatives sont déployées dans le namespace `production`. Les namespaces permettent d'isoler les environnements, d'appliquer des quotas, de gérer les droits RBAC et d'éviter les collisions de noms.

Les variables non sensibles sont dans le ConfigMap `techshop-config`. Les valeurs sensibles sont injectées par le Secret `techshop-secrets`. Aucune valeur sensible réelle n'est versionnée.

Les Deployments API et frontend utilisent `replicas: 2`, des requests/limits CPU et mémoire, et des sondes `livenessProbe` / `readinessProbe`. Les services API et Redis sont en `ClusterIP`. Le frontend et l'API sont exposés via un Ingress Controller NGINX avec les routes `/` et `/api`.

```bash
bash scripts/04_deploy_aks.sh
kubectl get pods -n production
kubectl get ingress -n production
kubectl get svc -n ingress-nginx
```

### Test de résilience

```bash
kubectl get pods -n production
kubectl delete pod <nom-du-pod-api> -n production
kubectl get pods -n production -w
```

Le Deployment recrée automatiquement le pod supprimé.

## 5. Étape 3 — Azure SQL, Service Bus et Azure Functions

### Azure SQL Database

Le projet utilise Azure SQL Database en modèle vCore, édition General Purpose Serverless. Ce choix est pertinent car le modèle vCore donne une vision plus claire des ressources CPU/mémoire, permet une évolution plus maîtrisée que le modèle DTU, et le mode Serverless convient aux charges variables ou aux projets étudiants pour limiter les coûts.

La table créée est :

```sql
CREATE TABLE dbo.commandes (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    client_id NVARCHAR(100) NOT NULL,
    montant DECIMAL(10,2) NOT NULL,
    statut NVARCHAR(30) NOT NULL,
    date_creation DATETIME2 NOT NULL
);
```

### Azure Service Bus

Un namespace Service Bus en SKU Standard est créé avec une file `commandes`. La chaîne de connexion est injectée en variable d'environnement depuis le Secret Kubernetes.

### API POST /commandes

L'API expose `POST /api/commandes`. À chaque commande, elle publie un message JSON dans Service Bus :

```json
{
  "client_id": "C-001",
  "montant": 129.9,
  "statut": "traite",
  "timestamp": "2026-06-25T10:00:00Z"
}
```

### Azure Function

L'Azure Function est déclenchée par la file `commandes`. Elle lit le message, désérialise le JSON, insère une ligne dans `dbo.commandes` et écrit un log simulant l'envoi d'un email.

```bash
bash scripts/05_deploy_function.sh
az functionapp log tail --resource-group $RESOURCE_GROUP --name $FUNCTION_APP
```

Test SQL :

```sql
SELECT TOP 10 * FROM dbo.commandes ORDER BY date_creation DESC;
```

## 6. Étape 4 — Azure Data Factory et Data Lake

Le compte ADLS Gen2 est créé avec l'espace de noms hiérarchique activé et la structure :

```text
raw/commandes/
processed/commandes/
```

ADLS Gen2 est plus adapté que Blob Storage seul car il ajoute un espace de noms hiérarchique, des répertoires réels, de meilleures performances analytiques, des opérations atomiques sur dossiers et une compatibilité avec les outils Hadoop/Spark.

Le dossier `adf/` contient les linked services, datasets, dataflow, pipeline et trigger. Le pipeline `PL_Commandes_Quotidien` extrait les commandes traitées depuis SQL, filtre celles dont le montant est supérieur à 50 €, ajoute une colonne `categorie` (`premium` si montant > 200, sinon `standard`) et écrit le résultat en Parquet dans `processed/commandes/`. Le trigger exécute le pipeline toutes les heures.

## 7. Bonus CI/CD GitHub Actions

Le fichier `.github/workflows/deploy.yml` déclenche au push sur `main` : login Azure, build des images Docker, push vers ACR et déploiement sur AKS avec `kubectl apply`.

Secrets GitHub nécessaires : `AZURE_CREDENTIALS`, `ACR_NAME`, `ACR_LOGIN_SERVER`, `AKS_RG`, `AKS_NAME`, `SERVICE_BUS_CONNECTION_STRING`, `SQL_CONNECTION_STRING`, `DB_PASSWORD`.

## 8. Captures d'écran à insérer

Ajouter dans `screenshots/` :

1. `01-acr-repositories.png` : repositories ACR ;
2. `02-docker-images-size.png` : taille des images Docker ;
3. `03-aks-nodes-ready.png` : deux nœuds AKS Ready ;
4. `04-pods-running.png` : pods Running dans `production` ;
5. `05-ingress-public-ip.png` : IP publique Ingress ;
6. `06-api-health.png` : test `/api/health` ;
7. `07-service-bus-message.png` : métrique/message Service Bus ;
8. `08-function-logs.png` : logs Azure Function ;
9. `09-sql-commandes-table.png` : contenu de la table commandes ;
10. `10-adf-run-succeeded.png` : pipeline ADF en succès ;
11. `11-datalake-parquet-file.png` : fichier Parquet dans `processed/commandes/` ;
12. `12-k8s-auto-healing.png` : suppression puis recréation d'un pod.

## 9. Conclusion

L'architecture répond aux objectifs du mini-projet et à la grille : Dockerfiles multi-stage, sécurité des conteneurs, AKS avec Ingress, ConfigMap/Secret, Service Bus, Azure Function, Azure SQL, ADF, ADLS Gen2, documentation structurée et workflow CI/CD bonus.
