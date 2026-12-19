
from data_generator import charger_dataset
from algorithms import (
    greedy_set_cover,
    branch_and_bound,
    genetic_algorithm
)


# ==========================================
# 1. GREEDY
# ==========================================

def executer_greedy():

    resultats = []

    for nom in ["Petite", "Moyenne", "Grande"]:

        zones, cameras, matrice = charger_dataset(nom)
        resultat = greedy_set_cover(matrice)

        resultats.append({
            "Dataset": nom,
            "Nombre_zones": len(zones),
            "Nombre_cameras": len(cameras),
            "Nombre_cameras_choisies": resultat["nombre_cameras"],
            "Temps": resultat["temps"],
            "Couverture_complete": resultat["couverture_complete"]
        })

    return resultats


# ==========================================
# 2. BRANCH AND BOUND
# ==========================================

def executer_branch_and_bound():

    resultats = []

    for nom in ["Petite", "Moyenne", "Grande"]:

        zones, cameras, matrice = charger_dataset(nom)

        resultat = branch_and_bound(matrice, time_limit=30)

        resultats.append({
            "Dataset": nom,
            "Nombre_zones": len(zones),
            "Nombre_cameras": len(cameras),
            "Nombre_cameras_choisies": resultat["nombre_cameras"],
            "Temps": resultat["temps"],
            "Optimal": resultat["optimal"],
            "Noeuds_explores": resultat["noeuds_explores"],
            "Couverture_complete": resultat["couverture_complete"]
        })

    return resultats


# ==========================================
# 3. ALGORITHME GENETIQUE
# ==========================================

def executer_genetic_algorithm():

    resultats = []

    for nom in ["Petite", "Moyenne", "Grande"]:

        zones, cameras, matrice = charger_dataset(nom)

        resultat = genetic_algorithm(
            matrice,
            population_size=100,
            generations=200,
            mutation_rate=0.02,
            seed=42
        )

        resultats.append({
            "Dataset": nom,
            "Nombre_zones": len(zones),
            "Nombre_cameras": len(cameras),
            "Nombre_cameras_choisies": resultat["nombre_cameras"],
            "Temps": resultat["temps"],
            "Couverture_complete": resultat["couverture_complete"],
            "Optimal": resultat["optimal"]
        })

    return resultats
