# Azure Data Factory — objets à importer

Ce dossier contient les définitions JSON attendues pour l'étape ADF : linked services, datasets, dataflow, pipeline et trigger horaire.

## Logique du pipeline

1. Source : table Azure SQL `dbo.commandes`.
2. Extraction : commandes avec `statut = 'traite'`.
3. Transformation : filtre `montant > 50`.
4. Transformation : ajout de `categorie` avec la règle `premium` si `montant > 200`, sinon `standard`.
5. Destination : fichier Parquet dans `techshop/processed/commandes/` sur ADLS Gen2.
6. Planification : exécution toutes les heures.

## Sécurité

Le linked service SQL utilise Key Vault ou l'interface sécurisée d'ADF Studio. Ne pas écrire de mot de passe dans Git.
