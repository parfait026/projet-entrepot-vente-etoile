-- 04. CRÉATION ET CHARGEMENT de la table de faits. Granularité : une ligne de facture.
-- CLUSTER BY range ensemble les lignes proches, donc une requête filtrée lit moins de données.
-- Pas de partition par date : dans le bac à sable, une partition expire au bout de 60 jours,
-- et nos données datent de 2009 à 2011.
CREATE OR REPLACE TABLE ventes_dw.fait_ventes
CLUSTER BY cle_date, cle_type_operation, cle_produit
AS
SELECT
  v.id_ligne,
  EXTRACT(YEAR FROM v.date_heure) * 10000
    + EXTRACT(MONTH FROM v.date_heure) * 100
    + EXTRACT(DAY FROM v.date_heure) AS cle_date,
  COALESCE(v.id_client, -1) AS cle_client,
  p.cle_produit,
  g.cle_pays,
  t.cle_type_operation,
  v.numero_facture,
  EXTRACT(HOUR FROM v.date_heure) AS heure,
  v.quantite,
  v.prix_unitaire,
  v.montant,
  v.est_doublon_exact
FROM ventes_brut.ventes_nettoyees AS v
LEFT JOIN ventes_dw.dim_produit AS p ON v.code_produit = p.code_produit
LEFT JOIN ventes_dw.dim_pays AS g ON v.pays = g.nom_pays
LEFT JOIN ventes_dw.dim_type_operation AS t ON v.type_operation = t.code_type;

-- Clés primaires et étrangères. BigQuery ne les contrôle pas (NOT ENFORCED) :
-- elles documentent le modèle et aident l'optimiseur. Le contrôle réel est dans le script 05.
ALTER TABLE ventes_dw.dim_date ADD PRIMARY KEY (cle_date) NOT ENFORCED;
ALTER TABLE ventes_dw.dim_client ADD PRIMARY KEY (cle_client) NOT ENFORCED;
ALTER TABLE ventes_dw.dim_produit ADD PRIMARY KEY (cle_produit) NOT ENFORCED;
ALTER TABLE ventes_dw.dim_pays ADD PRIMARY KEY (cle_pays) NOT ENFORCED;
ALTER TABLE ventes_dw.dim_type_operation ADD PRIMARY KEY (cle_type_operation) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD PRIMARY KEY (id_ligne) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD FOREIGN KEY (cle_date) REFERENCES ventes_dw.dim_date (cle_date) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD FOREIGN KEY (cle_client) REFERENCES ventes_dw.dim_client (cle_client) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD FOREIGN KEY (cle_produit) REFERENCES ventes_dw.dim_produit (cle_produit) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD FOREIGN KEY (cle_pays) REFERENCES ventes_dw.dim_pays (cle_pays) NOT ENFORCED;
ALTER TABLE ventes_dw.fait_ventes ADD FOREIGN KEY (cle_type_operation) REFERENCES ventes_dw.dim_type_operation (cle_type_operation) NOT ENFORCED;
