-- 06. Huit questions métier, chacune en une seule requête sur l'étoile.
-- Montants en livres sterling. Sauf mention contraire : marchandises seulement
-- (hors livraison, frais, remises et ajustements).
-- CA brut = ventes. CA net = ventes + annulations (dont les montants sont négatifs).

-- Q1. Comment le chiffre d'affaires évolue-t-il, mois par mois, entre 2010 et 2011 ?
-- Décembre est exclu : décembre 2011 s'arrête au 9.
SELECT
  d.mois,
  d.nom_mois,
  ROUND(SUM(IF(d.annee = 2010, f.montant, 0)), 0) AS ca_net_2010,
  ROUND(SUM(IF(d.annee = 2011, f.montant, 0)), 0) AS ca_net_2011,
  ROUND(100 * (SUM(IF(d.annee = 2011, f.montant, 0))
    / SUM(IF(d.annee = 2010, f.montant, 0)) - 1), 1) AS evolution_pct
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_date AS d ON f.cle_date = d.cle_date
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE t.code_type IN ('VENTE', 'ANNULATION') AND p.est_marchandise
  AND d.annee IN (2010, 2011) AND d.mois <= 11
GROUP BY d.mois, d.nom_mois
ORDER BY d.mois;

-- Q2. Quels sont les 10 produits qui rapportent le plus, une fois les annulations déduites ?
SELECT
  p.code_produit,
  p.nom_produit,
  ROUND(SUM(f.montant), 0) AS ca_net,
  SUM(f.quantite) AS unites_nettes
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE t.code_type IN ('VENTE', 'ANNULATION') AND p.est_marchandise
GROUP BY p.code_produit, p.nom_produit
ORDER BY ca_net DESC
LIMIT 10;

-- Q3. Quels pays, hors Royaume-Uni, pèsent le plus, et avec combien de clients ?
SELECT
  g.nom_pays,
  g.zone,
  ROUND(SUM(f.montant), 0) AS ca_net,
  COUNT(DISTINCT IF(f.cle_client <> -1, f.cle_client, NULL)) AS clients_identifies
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_pays AS g ON f.cle_pays = g.cle_pays
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE t.code_type IN ('VENTE', 'ANNULATION') AND p.est_marchandise
  AND g.nom_pays <> 'United Kingdom'
GROUP BY g.nom_pays, g.zone
ORDER BY ca_net DESC
LIMIT 10;

-- Q4. Quelle part des ventes est annulée chaque mois ? (remplace la question sur les retards)
SELECT
  d.annee_mois,
  ROUND(SUM(IF(t.code_type = 'VENTE', f.montant, 0)), 0) AS ca_brut,
  ROUND(-SUM(IF(t.code_type = 'ANNULATION', f.montant, 0)), 0) AS montant_annule,
  ROUND(-100 * SUM(IF(t.code_type = 'ANNULATION', f.montant, 0))
    / SUM(IF(t.code_type = 'VENTE', f.montant, 0)), 1) AS taux_annulation_pct
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_date AS d ON f.cle_date = d.cle_date
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE p.est_marchandise
GROUP BY d.annee_mois
ORDER BY d.annee_mois;

-- Q5. Le chiffre d'affaires dépend-il d'une poignée de clients ? (remplace la question sur les vendeurs)
-- Clients identifiés, répartis en dix groupes égaux du plus gros au plus petit.
WITH ca_client AS (
  SELECT f.cle_client, SUM(f.montant) AS ca_brut
  FROM ventes_dw.fait_ventes AS f
  JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
  JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
  WHERE t.code_type = 'VENTE' AND p.est_marchandise AND f.cle_client <> -1
  GROUP BY f.cle_client
),
groupes AS (
  SELECT ca_brut, NTILE(10) OVER (ORDER BY ca_brut DESC, cle_client) AS decile FROM ca_client
)
SELECT
  decile,
  COUNT(*) AS clients,
  ROUND(SUM(ca_brut), 0) AS ca_brut,
  ROUND(100 * SUM(ca_brut) / SUM(SUM(ca_brut)) OVER (), 1) AS part_pct
FROM groupes
GROUP BY decile
ORDER BY decile;

-- Q6. Les nouveaux clients reviennent-ils ? (remplace la question sur la satisfaction)
-- Part des clients qui rachètent, un autre jour, dans les 90 jours après leur premier achat.
-- Décembre 2009 est exclu (on ne sait pas qui était déjà client avant le début du fichier),
-- ainsi que les clients arrivés dans les 90 derniers jours (on n'a pas le recul nécessaire).
WITH achats AS (
  SELECT DISTINCT f.cle_client, d.date_jour, c.date_premier_achat
  FROM ventes_dw.fait_ventes AS f
  JOIN ventes_dw.dim_date AS d ON f.cle_date = d.cle_date
  JOIN ventes_dw.dim_client AS c ON f.cle_client = c.cle_client
  JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
  WHERE t.code_type = 'VENTE' AND f.cle_client <> -1
),
clients AS (
  SELECT
    cle_client,
    date_premier_achat,
    COUNTIF(date_jour > date_premier_achat
      AND DATE_DIFF(date_jour, date_premier_achat, DAY) <= 90) > 0 AS est_revenu
  FROM achats
  GROUP BY cle_client, date_premier_achat
)
SELECT
  FORMAT_DATE('%Y-%m', date_premier_achat) AS mois_arrivee,
  COUNT(*) AS nouveaux_clients,
  COUNTIF(est_revenu) AS revenus_sous_90_jours,
  ROUND(100 * COUNTIF(est_revenu) / COUNT(*), 1) AS taux_retour_pct
FROM clients
WHERE date_premier_achat >= DATE '2010-01-01' AND date_premier_achat <= DATE '2011-09-10'
GROUP BY mois_arrivee
ORDER BY mois_arrivee;

-- Q7. Quels jours et à quelles heures les commandes arrivent-elles ?
SELECT
  d.numero_jour,
  d.nom_jour,
  f.heure,
  COUNT(DISTINCT f.numero_facture) AS factures,
  ROUND(SUM(f.montant), 0) AS ca_brut
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_date AS d ON f.cle_date = d.cle_date
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE t.code_type = 'VENTE' AND p.est_marchandise
GROUP BY d.numero_jour, d.nom_jour, f.heure
ORDER BY d.numero_jour, f.heure;

-- Q8. Quels bons clients faut-il relancer en priorité ?
-- Au moins 5 jours d'achat, mais plus rien depuis 180 jours à la fin du fichier (9 décembre 2011).
SELECT
  c.code_client,
  c.date_dernier_achat,
  DATE_DIFF(DATE '2011-12-09', c.date_dernier_achat, DAY) AS jours_sans_achat,
  COUNT(DISTINCT f.cle_date) AS jours_d_achat,
  ROUND(SUM(f.montant), 0) AS ca_brut
FROM ventes_dw.fait_ventes AS f
JOIN ventes_dw.dim_client AS c ON f.cle_client = c.cle_client
JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
WHERE t.code_type = 'VENTE' AND p.est_marchandise AND f.cle_client <> -1
  AND DATE_DIFF(DATE '2011-12-09', c.date_dernier_achat, DAY) > 180
GROUP BY c.code_client, c.date_dernier_achat
HAVING COUNT(DISTINCT f.cle_date) >= 5
ORDER BY ca_brut DESC
LIMIT 20;
