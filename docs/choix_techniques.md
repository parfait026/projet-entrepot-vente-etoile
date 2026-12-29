# Choix techniques

Ce document sert à préparer la soutenance : chaque membre du groupe doit pouvoir expliquer ces points.

## Le modèle

**Quelle est la granularité ?** Une ligne de facture, c'est-à-dire un produit sur une facture. C'est
le niveau le plus fin de la source : on peut toujours regrouper ensuite, jamais redescendre.

**Pourquoi une étoile plutôt qu'une seule grande table ?** Les nombres sont dans une table, les
descriptions dans cinq petites tables. Le nom d'un produit est corrigé à un seul endroit, et chaque
question suit le même schéma : les faits, plus les dimensions utiles, un filtre et un regroupement.

**Pourquoi une dimension « type d'opération » ?** Le fichier mélange ventes, annulations, corrections
de stock à prix nul et ajustements comptables. Au lieu de supprimer des lignes, on les étiquette.
Rien n'est perdu, et on choisit ce que l'on compte.

**Pourquoi le pays n'est-il pas dans la dimension client ?** 13 clients ont des factures dans
plusieurs pays, et les ventes sans client identifié ont quand même un pays.

**Pourquoi un client numéro -1 ?** 23 % des lignes n'ont pas de client. Sans cette ligne « inconnu »,
une jointure les ferait disparaître du chiffre d'affaires sans prévenir.

## Le nettoyage

| Constat dans le fichier | Décision |
|---|---|
| Les factures du 1er au 9 décembre 2010 sont dans les deux feuilles : 22 523 lignes, 377 488 £ | On ne garde qu'un exemplaire. Les deux copies sont identiques. |
| 11 812 autres lignes sont identiques en tout point à une autre ligne de la même facture | On les garde et on les signale (`est_doublon_exact`). |
| Codes article en majuscules et minuscules (`85123A`, `85123a`) | Mis en majuscules. |
| Plusieurs libellés par code, dont des notes comme « ? » ou « wrongly marked carton » | On retient le libellé le plus fréquent parmi les ventes. |
| Frais de port, remises, commissions et créances perdues saisis comme des articles | Classés par `categorie`, exclus par `est_marchandise`. |

**Pourquoi garder les 11 812 lignes identiques ?** La source n'a pas de numéro de ligne. Deux lignes
identiques peuvent être une erreur, ou le même article saisi deux fois. Rien ne permet de trancher.
L'enjeu est faible : 57 481 £ de ventes, soit 0,3 % du total. Pour les exclure, il suffit d'ajouter
`AND NOT f.est_doublon_exact` à une requête.

## BigQuery

**Pourquoi BigQuery ?** Il est cité par le sujet, gratuit sans carte bancaire, et sépare bien l'entrepôt du tableau
de bord. Un million de lignes tiendrait sur un ordinateur, mais les mêmes scripts serviraient pour cent fois plus.

**Pourquoi deux zones ?** `ventes_brut` garde la copie de la source et l'étape de nettoyage. `ventes_dw` contient
l'étoile, que lit le tableau de bord. On peut donc tout reconstruire sans revenir au fichier Excel.

**Pourquoi `CREATE OR REPLACE TABLE ... AS SELECT` et pas `INSERT` ?** Le BigQuery gratuit (*sandbox*) refuse
`INSERT`. Autre avantage : relancer un script redonne toujours le même résultat, sans doubler les lignes.

**Pourquoi ne pas partitionner par date ?** Dans la version gratuite, les partitions expirent après
60 jours. Avec des dates de 2009 à 2011, elles risqueraient de disparaître aussitôt. On utilise
`CLUSTER BY`, suffisant pour un million de lignes.

**À quoi servent des clés « NOT ENFORCED » ?** BigQuery ne vérifie pas les clés. Elles documentent le
modèle et aident l'optimiseur. L'unicité et les liens sont donc contrôlés par les tests 5, 6 et 7.

**Pourquoi le type `NUMERIC` pour les montants ?** `FLOAT64` arrondit en binaire ; `NUMERIC` calcule en
décimal exact.

## Power BI Desktop

**Que fait Power BI, puisque l'étoile est déjà dans BigQuery ?** Il importe les tables de `ventes_dw`, les relie,
puis calcule les mesures en DAX. Le nettoyage et la construction de l'étoile restent en SQL, dans l'entrepôt.

**Pourquoi importer les données au lieu d'interroger BigQuery à chaque clic ?** Les pages répondent plus vite, et
la démonstration fonctionne sans connexion. En échange, il faut cliquer sur *Actualiser* pour voir de nouvelles
données.

**Pourquoi des relations à sens unique ?** Les dimensions filtrent les faits, jamais l'inverse. C'est la
règle de l'étoile, et elle évite des totaux faux.

**Pourquoi des tests dans BigQuery et dans Power BI ?** Les tests SQL contrôlent la construction de l'étoile. Ceux
de Power BI contrôlent que rien ne s'est perdu pendant l'import.

**Comment les clients sont-ils segmentés ?** Avec deux questions : a-t-il acheté au moins 5 jours différents, et
est-il absent depuis plus de 180 jours au 9 décembre 2011 ? Ces seuils sont nos choix ; avec d'autres, les
effectifs changent.

## Les questions adaptées

Le sujet cite les retards, les vendeurs et la satisfaction, prévus pour les données Olist. Notre
fichier ne contient ni date de livraison, ni vendeur, ni note client.

| Thème du sujet | Notre question |
|---|---|
| Retards | Q4 : quelle part des ventes est annulée ? |
| Vendeurs | Q5 : le chiffre d'affaires dépend-il de quelques clients ? |
| Satisfaction | Q6 : les nouveaux clients reviennent-ils ? |

## Limites à reconnaître

- L'annulation n'est pas reliée à sa facture d'origine : le taux de Q4 compare deux montants du même mois.
- Revenir acheter n'est pas la même chose qu'être satisfait : Q6 est un indice, pas une mesure.
- Q5, Q6 et Q8 ne voient que les clients identifiés, soit 87 % des ventes de marchandises.
- Décembre 2011 s'arrête au 9.
- Les tables de la version gratuite de BigQuery expirent après 60 jours : il faut alors relancer les scripts.
