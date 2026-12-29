"""Convertit online_retail_II.xlsx (2 feuilles) en un seul fichier Parquet pour BigQuery.

Aucun nettoyage ici : le fichier produit est la copie fidèle de la source.
Tout le nettoyage se fait en SQL, dans l'entrepôt, pour rester visible et vérifiable.

Usage : python preparation/preparer_fichier.py chemin/online_retail_II.xlsx
"""
import sys
from pathlib import Path

import pandas as pd

COLONNES = {
    "Invoice": "numero_facture",
    "StockCode": "code_produit",
    "Description": "description",
    "Quantity": "quantite",
    "InvoiceDate": "date_facture",
    "Price": "prix_unitaire",
    "Customer ID": "id_client",
    "Country": "pays",
}


def main(source: str) -> None:
    feuilles = pd.read_excel(
        source,
        sheet_name=None,
        engine="calamine",
        dtype={"Invoice": str, "StockCode": str, "Description": str},
    )
    df = pd.concat(
        [f.rename(columns=COLONNES).assign(feuille=nom) for nom, f in feuilles.items()],
        ignore_index=True,
    )
    # La source n'a pas d'identifiant de ligne : on en crée un, pour la traçabilité.
    df.insert(0, "id_ligne", range(1, len(df) + 1))
    df["id_client"] = df["id_client"].astype("Int64")
    # La date part en texte ISO : le type sera fixé en SQL, sans ambiguïté de fuseau.
    df["date_facture"] = df["date_facture"].dt.strftime("%Y-%m-%d %H:%M:%S")

    sortie = Path("donnees/ventes_brutes.parquet")
    sortie.parent.mkdir(exist_ok=True)
    df.to_parquet(sortie, index=False)
    print(f"{len(df)} lignes écrites dans {sortie} ({sortie.stat().st_size / 1e6:.1f} Mo)")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
