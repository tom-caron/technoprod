# Captures d'écran à fournir dans le rendu final

Les captures ne peuvent être produites qu'après déploiement réel sur ton abonnement Azure. Ajoute-les dans ce dossier avec les noms suivants pour répondre à la grille :

1. `01-acr-repositories.png` : résultat de `az acr repository list --name $ACR_NAME --output table`.
2. `02-docker-images-size.png` : résultat de `docker images | grep techshop` montrant l'image API < 200 Mo.
3. `03-aks-nodes-ready.png` : résultat de `kubectl get nodes` avec 2 nœuds Ready.
4. `04-pods-running.png` : résultat de `kubectl get pods -n production`.
5. `05-ingress-public-ip.png` : résultat de `kubectl get svc -n ingress-nginx` avec une IP publique.
6. `06-api-health.png` : navigateur ou terminal montrant `http://<IP>/api/health`.
7. `07-service-bus-message.png` : Azure Portal montrant la file `commandes` et les métriques.
8. `08-function-logs.png` : logs Application Insights ou `az functionapp log tail`.
9. `09-sql-commandes-table.png` : résultat `SELECT TOP 10 * FROM dbo.commandes`.
10. `10-adf-run-succeeded.png` : Azure Data Factory Monitor avec pipeline `Succeeded`.
11. `11-datalake-parquet-file.png` : fichier Parquet dans `processed/commandes/`.
12. `12-k8s-auto-healing.png` : suppression d'un pod puis recréation automatique.
