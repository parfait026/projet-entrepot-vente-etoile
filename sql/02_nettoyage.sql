-- 02. CHARGEMENT, zone brute. Nettoyage : types, codes harmonisés, recouvrement supprimé, lignes qualifiées.
-- CREATE OR REPLACE TABLE ... AS SELECT crée la table et la charge en une seule instruction :
-- le bac à sable gratuit de BigQuery n'accepte pas INSERT, UPDATE, DELETE ni MERGE.
CREATE OR REPLACE TABLE ventes_brut.ventes_nettoyees AS
WITH factures_feuille_2 AS (
  SELECT DISTINCT numero_facture
  FROM ventes_brut.ventes_brutes
  WHERE feuille = 'Year 2010-2011'
),
sans_recouvrement AS (
  -- Les deux feuilles contiennent toutes deux les factures du 1er au 9 décembre 2010.
  -- On garde celles de la feuille 2010-2011.
  SELECT b.*
  FROM ventes_brut.ventes_brutes AS b
  LEFT JOIN factures_feuille_2 AS f ON b.numero_facture = f.numero_facture
  WHERE b.feuille = 'Year 2010-2011' OR f.numero_facture IS NULL
),
typees AS (
  SELECT
    id_ligne,
    numero_facture,
    UPPER(TRIM(code_produit)) AS code_produit,
    NULLIF(TRIM(description), '') AS description,
    CAST(date_facture AS DATETIME) AS date_heure,
    CAST(quantite AS INT64) AS quantite,
    ROUND(CAST(prix_unitaire AS NUMERIC), 4) AS prix_unitaire,
    CAST(id_client AS INT64) AS id_client,
    TRIM(pays) AS pays
  FROM sans_recouvrement
)
SELECT
  id_ligne,
  numero_facture,
  code_produit,
  description,
  date_heure,
  quantite,
  prix_unitaire,
  quantite * prix_unitaire AS montant,
  id_client,
  pays,
  CASE
    WHEN numero_facture LIKE 'C%' THEN 'ANNULATION'
    WHEN numero_facture LIKE 'A%' THEN 'AJUSTEMENT_COMPTABLE'
    WHEN prix_unitaire = 0 THEN 'PRIX_ZERO'
    ELSE 'VENTE'
  END AS type_operation,
  -- Lignes identiques en tout point : signalées, pas supprimées. Rien ne prouve que ce sont des erreurs.
  ROW_NUMBER() OVER (
    PARTITION BY numero_facture, code_produit, description, date_heure, quantite, prix_unitaire
    ORDER BY id_ligne
  ) > 1 AS est_doublon_exact
FROM typees;
