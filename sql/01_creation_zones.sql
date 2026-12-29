-- 01. CRÉATION. Les deux zones de l'entrepôt.
-- ventes_brut : la copie de la source, puis sa version nettoyée.
-- ventes_dw   : le modèle en étoile, seule zone lue par le tableau de bord.
-- Sans région imposée : les deux zones se créent dans la région par défaut du projet (souvent US).
CREATE SCHEMA IF NOT EXISTS ventes_brut;
CREATE SCHEMA IF NOT EXISTS ventes_dw;

-- Ensuite, charger ventes_brutes.parquet dans la table ventes_brut.ventes_brutes : bouton
-- « Importer » de la console (README, étape 2), ou cette commande dans Cloud Shell :
--   bq load --source_format=PARQUET ventes_brut.ventes_brutes ventes_brutes.parquet
-- L'instruction SQL LOAD DATA ne lit que Cloud Storage, qui demande un compte de facturation.
-- Puis exécuter les scripts 02 à 06 dans l'ordre.
