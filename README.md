L'entrepôt qui fait parler les ventes : le modèle en étoile
Projet final du cours Big Data et Cloud Computing, sujet 9.
Un grossiste britannique de cadeaux vend en ligne. Ses deux années de factures (décembre 2009 à
décembre 2011, plus d'un million de lignes) contiennent des doublons, des annulations et des lignes qui
ne sont pas des ventes. Nous les rangeons dans un modèle en étoile, puis nous répondons à des questions
métier dans un tableau de bord Power BI.
![Modèle en étoile](modele/modele_en_etoile.jpeg)
Structure du dépôt
Élément	Contenu
`modele/modele\\\_en\\\_etoile.loo`	Le schéma conceptuel, à ouvrir avec Looping
`modele/modele\\\_en\\\_etoile.jpeg`	L'image du schéma
`modele/modele\\\_looping.sql`	Script SQL qui décrit les 6 tables et leurs clés, pour Looping
`tableau\\\_de\\\_bord/tableau\\\_de\\\_bord.pbip`	Le fichier à ouvrir dans Power BI Desktop
`tableau\\\_de\\\_bord/tableau\\\_de\\\_bord.SemanticModel/`	Les tables, les transformations, les relations et les mesures
`tableau\\\_de\\\_bord/tableau\\\_de\\\_bord.Report/`	Les 6 pages du tableau de bord
Le projet Power BI est au format `.pbip` : tout est en fichiers texte, lisibles sur GitHub. Les 3 éléments
de `tableau\\\_de\\\_bord/` vont ensemble, il ne faut ni les renommer ni les séparer.
Architecture
```
ventes\\\_brutes.parquet     les ventes brutes, 1 067 371 lignes
        |  Power Query (M)
ventes\\\_nettoyees          types corrigés, période en double retirée, lignes qualifiées
        |  Power Query (M)
étoile                    fait\\\_ventes + 5 dimensions
        |  DAX
mesures, 12 tests de qualité, segments de clients
        |
6 pages Power BI
```
Table de faits. `fait\\\_ventes` contient une ligne par article de facture : quantité, prix, montant.
Dimensions. `dim\\\_date`, `dim\\\_client`, `dim\\\_produit`, `dim\\\_pays`, `dim\\\_type\\\_operation` (vente, annulation,
prix nul ou ajustement comptable).
Tables annexes. `tests\\\_qualite` et `controle\\\_source` servent aux contrôles ; `pareto\\\_clients` et
`segments\\\_clients` servent à l'analyse des clients.
Le code de chaque table est dans `tableau\\\_de\\\_bord/tableau\\\_de\\\_bord.SemanticModel/definition/tables/`.
Les 12 tests sont dans `tests\\\_qualite.tmdl`, les principales mesures dans `fait\\\_ventes.tmdl`.
Le tableau de bord
Page	Ce qu'elle montre
Vue d'ensemble	CA net par mois, taux d'annulation, factures par jour et par heure
Produits et pays	Les 10 premiers produits, les pays hors Royaume-Uni, les zones
Clients	Les plus gros clients, le taux de retour, les bons clients à relancer
Carte	Le CA net par pays, en 5 classes, en Europe et dans le monde
Pareto	La part du CA faite par les plus gros clients
Segments	Les clients fidèles, récents, à relancer et perdus
Installation et exécution
Il faut Windows et Power BI Desktop
(gratuit). Looping, gratuit aussi, sert seulement à ouvrir le fichier `.loo`.
Télécharger le dépôt (Code > Download ZIP) et l'extraire dans un dossier au chemin court, comme `C:\\\\projet`.
Se procurer `ventes\\\_brutes.parquet` auprès du groupe, ou le préparer comme expliqué dans « Données ».
Ouvrir `tableau\\\_de\\\_bord/tableau\\\_de\\\_bord.pbip`. Sans les données, les visuels sont vides : c'est normal.
Dans Transformer les données, sélectionner la requête `ventes\\\_brutes`, puis Éditeur avancé. Remplacer le
chemin entre guillemets par celui du fichier sur votre ordinateur.
Cliquer sur Fermer et appliquer, puis sur Actualiser.
Vérifier la table `tests\\\_qualite` : les 12 lignes doivent indiquer « OK ».
Données
Source : Online Retail II, UCI Machine Learning
Repository, licence CC BY 4.0. Le fichier d'origine est un Excel de 2 feuilles.
`ventes\\\_brutes.parquet` réunit ces 2 feuilles sans rien nettoyer, avec les colonnes `id\\\_ligne`, `feuille`,
`numero\\\_facture`, `code\\\_produit`, `description`, `quantite`, `date\\\_facture`, `prix\\\_unitaire`, `id\\\_client`
et `pays`. Les données ne sont pas dans le dépôt.
Fonds de carte : Natural Earth, domaine public.
Limites
L'entrepôt est construit dans Power BI Desktop, pas dans BigQuery ni Redshift.
Environ 13 % du CA brut vient de ventes sans numéro de client : elles comptent dans le CA, mais pas dans
l'analyse des clients.
Décembre 2011 s'arrête au 9 : ce mois ne se compare pas aux autres.
Les seuils des segments (5 jours d'achat, 180 jours d'absence) sont nos choix.
