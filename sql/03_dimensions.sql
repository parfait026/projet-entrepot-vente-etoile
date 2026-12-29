-- 03. CRÉATION ET CHARGEMENT des cinq dimensions.
-- La table de faits est supprimée d'abord : ses clés étrangères pointent vers les dimensions.
-- Elle est entièrement reconstruite par le script 04.
DROP TABLE IF EXISTS ventes_dw.fait_ventes;

-- Quand ? Un jour par ligne, années complètes, y compris les jours sans vente.
CREATE OR REPLACE TABLE ventes_dw.dim_date AS
SELECT
  EXTRACT(YEAR FROM j) * 10000 + EXTRACT(MONTH FROM j) * 100 + EXTRACT(DAY FROM j) AS cle_date,
  j AS date_jour,
  EXTRACT(YEAR FROM j) AS annee,
  EXTRACT(QUARTER FROM j) AS trimestre,
  EXTRACT(MONTH FROM j) AS mois,
  CASE EXTRACT(MONTH FROM j)
    WHEN 1 THEN 'janvier' WHEN 2 THEN 'février' WHEN 3 THEN 'mars'
    WHEN 4 THEN 'avril' WHEN 5 THEN 'mai' WHEN 6 THEN 'juin'
    WHEN 7 THEN 'juillet' WHEN 8 THEN 'août' WHEN 9 THEN 'septembre'
    WHEN 10 THEN 'octobre' WHEN 11 THEN 'novembre' ELSE 'décembre'
  END AS nom_mois,
  FORMAT_DATE('%Y-%m', j) AS annee_mois,
  -- 1 = lundi ... 7 = dimanche (le 1er janvier 2001 était un lundi)
  MOD(DATE_DIFF(j, DATE '2001-01-01', DAY), 7) + 1 AS numero_jour,
  CASE MOD(DATE_DIFF(j, DATE '2001-01-01', DAY), 7) + 1
    WHEN 1 THEN 'lundi' WHEN 2 THEN 'mardi' WHEN 3 THEN 'mercredi'
    WHEN 4 THEN 'jeudi' WHEN 5 THEN 'vendredi' WHEN 6 THEN 'samedi'
    ELSE 'dimanche'
  END AS nom_jour,
  MOD(DATE_DIFF(j, DATE '2001-01-01', DAY), 7) + 1 >= 6 AS est_weekend
FROM UNNEST(GENERATE_DATE_ARRAY(DATE '2009-01-01', DATE '2011-12-31')) AS j;

-- Qui ? Un client par ligne, plus la ligne -1 pour les ventes sans client identifié.
CREATE OR REPLACE TABLE ventes_dw.dim_client AS
SELECT
  id_client AS cle_client,
  CAST(id_client AS STRING) AS code_client,
  'Identifié' AS statut_client,
  MIN(IF(type_operation = 'VENTE', DATE(date_heure), NULL)) AS date_premier_achat,
  MAX(IF(type_operation = 'VENTE', DATE(date_heure), NULL)) AS date_dernier_achat
FROM ventes_brut.ventes_nettoyees
WHERE id_client IS NOT NULL
GROUP BY id_client
UNION ALL
SELECT -1, 'Inconnu', 'Non identifié', CAST(NULL AS DATE), CAST(NULL AS DATE);

-- Quoi ? Un code article par ligne.
CREATE OR REPLACE TABLE ventes_dw.dim_produit AS
WITH libelles AS (
  -- Un code peut porter plusieurs libellés, dont des notes d'entrepôt ("damaged", "?").
  -- On retient le plus fréquent parmi les vraies ventes, à défaut parmi le reste.
  SELECT
    code_produit,
    description,
    ROW_NUMBER() OVER (
      PARTITION BY code_produit
      ORDER BY COUNTIF(type_operation = 'VENTE') DESC, COUNT(*) DESC, description
    ) AS rang
  FROM ventes_brut.ventes_nettoyees
  WHERE description IS NOT NULL
  GROUP BY code_produit, description
),
codes AS (
  SELECT DISTINCT code_produit FROM ventes_brut.ventes_nettoyees
),
classes AS (
  SELECT
    c.code_produit,
    COALESCE(l.description, 'Sans description') AS nom_produit,
    CASE
      WHEN REGEXP_CONTAINS(c.code_produit, r'^[0-9]{5}[A-Z]{0,2}$') THEN 'Marchandise'
      WHEN c.code_produit LIKE 'DCGS%' OR c.code_produit IN ('PADS', 'SP1002') THEN 'Marchandise'
      WHEN c.code_produit LIKE 'GIFT%' THEN 'Chèque-cadeau'
      WHEN c.code_produit IN ('POST', 'DOT', 'C2', 'C3') THEN 'Livraison'
      WHEN c.code_produit = 'D' THEN 'Remise'
      WHEN c.code_produit = 'M' THEN 'Saisie manuelle'
      WHEN c.code_produit IN ('AMAZONFEE', 'BANK CHARGES', 'CRUK') THEN 'Frais et commissions'
      WHEN c.code_produit IN ('ADJUST', 'ADJUST2', 'B') THEN 'Ajustement'
      WHEN c.code_produit = 'S' THEN 'Échantillon'
      WHEN c.code_produit LIKE 'TEST%' THEN 'Test'
      ELSE 'À classer'
    END AS categorie
  FROM codes AS c
  LEFT JOIN libelles AS l ON c.code_produit = l.code_produit AND l.rang = 1
)
SELECT
  ROW_NUMBER() OVER (ORDER BY code_produit) AS cle_produit,
  code_produit,
  nom_produit,
  categorie,
  categorie = 'Marchandise' AS est_marchandise
FROM classes;

-- Où ? Un pays de facturation par ligne. L'Union européenne est celle de 2009-2011.
CREATE OR REPLACE TABLE ventes_dw.dim_pays AS
SELECT
  ROW_NUMBER() OVER (ORDER BY pays) AS cle_pays,
  pays AS nom_pays,
  CASE
    WHEN pays = 'United Kingdom' THEN 'Royaume-Uni'
    WHEN pays IN ('EIRE', 'Germany', 'France', 'Netherlands', 'Spain', 'Belgium', 'Portugal',
                  'Italy', 'Sweden', 'Cyprus', 'Finland', 'Austria', 'Denmark', 'Greece',
                  'Poland', 'Malta', 'Lithuania', 'Czech Republic', 'European Community')
      THEN 'Union européenne (hors Royaume-Uni)'
    WHEN pays IN ('Switzerland', 'Norway', 'Iceland', 'Channel Islands') THEN 'Europe hors UE'
    WHEN pays = 'Unspecified' THEN 'Non précisé'
    ELSE 'Reste du monde'
  END AS zone
FROM (SELECT DISTINCT pays FROM ventes_brut.ventes_nettoyees);

-- Quel type de ligne ? C'est cette dimension qui évite de compter une annulation comme une vente.
CREATE OR REPLACE TABLE ventes_dw.dim_type_operation AS
SELECT 1 AS cle_type_operation, 'VENTE' AS code_type, 'Vente facturée' AS libelle
UNION ALL SELECT 2, 'ANNULATION', 'Annulation ou retour (facture en C)'
UNION ALL SELECT 3, 'PRIX_ZERO', 'Ligne à prix nul : correction de stock ou article offert'
UNION ALL SELECT 4, 'AJUSTEMENT_COMPTABLE', 'Ajustement comptable (facture en A)';
