-- 05. TESTS DE QUALITÉ. Chaque test compte des anomalies : 0 attendu partout.
WITH brut AS (
  SELECT *, feuille = 'Year 2009-2010' AS est_feuille_1 FROM ventes_brut.ventes_brutes
),
communes AS (
  -- Factures présentes dans les deux feuilles
  SELECT numero_facture FROM brut GROUP BY numero_facture HAVING COUNT(DISTINCT feuille) = 2
),
tests AS (
  SELECT 1 AS numero, 'Chargement : 1 067 371 lignes, comme dans le fichier source' AS test,
    ABS(COUNT(*) - 1067371) AS anomalies FROM brut
  UNION ALL
  SELECT 2, 'Recouvrement : les factures communes ont autant de lignes dans les deux feuilles',
    COUNT(*) FROM (
      SELECT b.numero_facture FROM brut AS b
      JOIN communes AS c ON b.numero_facture = c.numero_facture
      GROUP BY b.numero_facture
      HAVING COUNTIF(b.est_feuille_1) <> COUNTIF(NOT b.est_feuille_1)
        OR ABS(SUM(IF(b.est_feuille_1, 1, -1) * b.quantite * b.prix_unitaire)) > 0.001)
  UNION ALL
  SELECT 3, 'Aucune ligne perdue : faits = brut - recouvrement',
    ABS((SELECT COUNT(*) FROM ventes_dw.fait_ventes)
      - (SELECT COUNT(*) FROM brut)
      + (SELECT COUNT(*) FROM brut AS b JOIN communes AS c ON b.numero_facture = c.numero_facture
         WHERE b.est_feuille_1))
  UNION ALL
  SELECT 4, 'Aucun montant perdu : total des faits = total brut - recouvrement (à 1 livre près)',
    IF(ABS((SELECT CAST(SUM(montant) AS FLOAT64) FROM ventes_dw.fait_ventes)
      - (SELECT SUM(quantite * prix_unitaire) FROM brut)
      + (SELECT SUM(b.quantite * b.prix_unitaire) FROM brut AS b
         JOIN communes AS c ON b.numero_facture = c.numero_facture
         WHERE b.est_feuille_1)) < 1, 0, 1)
  UNION ALL
  SELECT 5, 'Clé primaire unique : fait_ventes',
    COUNT(*) - COUNT(DISTINCT id_ligne) FROM ventes_dw.fait_ventes
  UNION ALL
  SELECT 6, 'Clés primaires uniques : les cinq dimensions',
    (SELECT COUNT(*) - COUNT(DISTINCT cle_date) FROM ventes_dw.dim_date)
    + (SELECT COUNT(*) - COUNT(DISTINCT cle_client) FROM ventes_dw.dim_client)
    + (SELECT COUNT(*) - COUNT(DISTINCT code_produit) FROM ventes_dw.dim_produit)
    + (SELECT COUNT(*) - COUNT(DISTINCT nom_pays) FROM ventes_dw.dim_pays)
    + (SELECT COUNT(*) - COUNT(DISTINCT code_type) FROM ventes_dw.dim_type_operation)
  UNION ALL
  SELECT 7, 'Clés étrangères : chaque ligne trouve sa date, son client, son produit, son pays, son type',
    COUNT(*) FROM ventes_dw.fait_ventes AS f
    LEFT JOIN ventes_dw.dim_date AS d ON f.cle_date = d.cle_date
    LEFT JOIN ventes_dw.dim_client AS c ON f.cle_client = c.cle_client
    LEFT JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
    LEFT JOIN ventes_dw.dim_pays AS g ON f.cle_pays = g.cle_pays
    LEFT JOIN ventes_dw.dim_type_operation AS t ON f.cle_type_operation = t.cle_type_operation
    WHERE d.cle_date IS NULL OR c.cle_client IS NULL OR p.cle_produit IS NULL
      OR g.cle_pays IS NULL OR t.cle_type_operation IS NULL
  UNION ALL
  SELECT 8, 'Ventes : quantité et prix strictement positifs',
    COUNT(*) FROM ventes_dw.fait_ventes
    WHERE cle_type_operation = 1 AND (quantite <= 0 OR prix_unitaire <= 0)
  UNION ALL
  SELECT 9, 'Annulations de marchandise : quantité toujours négative',
    COUNT(*) FROM ventes_dw.fait_ventes AS f
    JOIN ventes_dw.dim_produit AS p ON f.cle_produit = p.cle_produit
    WHERE f.cle_type_operation = 2 AND p.est_marchandise AND f.quantite >= 0
  UNION ALL
  SELECT 10, 'Tous les codes article sont classés',
    COUNT(*) FROM ventes_dw.dim_produit WHERE categorie = 'À classer'
  UNION ALL
  SELECT 11, 'Une facture = un seul client et un seul pays',
    COUNT(*) FROM (
      SELECT numero_facture FROM ventes_dw.fait_ventes GROUP BY numero_facture
      HAVING COUNT(DISTINCT cle_client) > 1 OR COUNT(DISTINCT cle_pays) > 1)
  UNION ALL
  SELECT 12, 'Dates comprises entre le 1er décembre 2009 et le 9 décembre 2011',
    COUNT(*) FROM ventes_dw.fait_ventes WHERE cle_date < 20091201 OR cle_date > 20111209
)
SELECT numero, test, anomalies, IF(anomalies = 0, 'OK', 'ÉCHEC') AS resultat
FROM tests
ORDER BY numero;
