CREATE TABLE dim_date(
   cle_date INT,
   date_jour DATE NOT NULL,
   annee INT NOT NULL,
   trimestre INT NOT NULL,
   mois INT NOT NULL,
   nom_mois VARCHAR(10) NOT NULL,
   annee_mois VARCHAR(7) NOT NULL,
   numero_jour INT NOT NULL,
   nom_jour VARCHAR(10) NOT NULL,
   est_weekend BOOLEAN NOT NULL,
   PRIMARY KEY(cle_date)
);

CREATE TABLE dim_client(
   cle_client INT,
   code_client VARCHAR(10) NOT NULL,
   statut_client VARCHAR(20) NOT NULL,
   date_premier_achat DATE,
   date_dernier_achat DATE,
   PRIMARY KEY(cle_client)
);

CREATE TABLE dim_produit(
   cle_produit INT,
   code_produit VARCHAR(20) NOT NULL,
   nom_produit VARCHAR(100) NOT NULL,
   categorie VARCHAR(30) NOT NULL,
   est_marchandise BOOLEAN NOT NULL,
   PRIMARY KEY(cle_produit)
);

CREATE TABLE dim_pays(
   cle_pays INT,
   nom_pays VARCHAR(50) NOT NULL,
   zone VARCHAR(50) NOT NULL,
   PRIMARY KEY(cle_pays)
);

CREATE TABLE dim_type_operation(
   cle_type_operation INT,
   code_type VARCHAR(30) NOT NULL,
   libelle VARCHAR(100) NOT NULL,
   PRIMARY KEY(cle_type_operation)
);

CREATE TABLE fait_ventes(
   id_ligne INT,
   numero_facture VARCHAR(10) NOT NULL,
   heure INT NOT NULL,
   quantite INT NOT NULL,
   prix_unitaire DECIMAL(12,4) NOT NULL,
   montant DECIMAL(15,4) NOT NULL,
   est_doublon_exact BOOLEAN NOT NULL,
   cle_date INT NOT NULL,
   cle_client INT NOT NULL,
   cle_produit INT NOT NULL,
   cle_pays INT NOT NULL,
   cle_type_operation INT NOT NULL,
   PRIMARY KEY(id_ligne),
   FOREIGN KEY(cle_date) REFERENCES dim_date(cle_date),
   FOREIGN KEY(cle_client) REFERENCES dim_client(cle_client),
   FOREIGN KEY(cle_produit) REFERENCES dim_produit(cle_produit),
   FOREIGN KEY(cle_pays) REFERENCES dim_pays(cle_pays),
   FOREIGN KEY(cle_type_operation) REFERENCES dim_type_operation(cle_type_operation)
);
