
import csv
import numpy as np
from pathlib import Path

# Chemin du dossier contenant les datasets
PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "Results" / "Datasets"

DATASETS = {
    "Petite": "data_petit.csv",
    "Moyenne": "data_moyen.csv",
    "Grande": "data_grand.csv"
}


def charger_dataset(nom):
    fichier = DATA_DIR / DATASETS[nom]

    with open(fichier, "r", encoding="utf-8-sig", newline="") as f:
        lecteur = csv.DictReader(f)

        colonnes = lecteur.fieldnames
        if not colonnes or colonnes[0] != "zone":
            raise ValueError("Format CSV invalide.")

        zones = []
        matrice = []

        for ligne in lecteur:
            zones.append(ligne["zone"])
            valeurs = [int(ligne[c]) for c in colonnes[1:]]
            matrice.append(valeurs)

    matrice = np.array(matrice, dtype=int)

    # Vérification des données
    if not np.isin(matrice, [0, 1]).all():
        raise ValueError("La matrice doit contenir uniquement 0 et 1.")

    if np.any(matrice.sum(axis=1) == 0):
        raise ValueError("Une zone n'est couverte par aucune caméra.")

    if np.any(matrice.sum(axis=0) == 0):
        raise ValueError("Une caméra ne couvre aucune zone.")

    return zones, colonnes[1:], matrice


def verifier_datasets():
    for nom in DATASETS:
        zones, cameras, matrice = charger_dataset(nom)

        print(f"\nDataset {nom}")
        print("Nombre de zones :", len(zones))
        print("Nombre de caméras :", len(cameras))
        print("Dimensions :", matrice.shape)
        print("Vérification : OK")


if __name__ == "__main__":
    verifier_datasets()
