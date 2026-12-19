
import numpy as np
import time
import math

def greedy_set_cover(matrice):

    debut = time.perf_counter()

    matrice = np.asarray(matrice, dtype=int)

    nb_zones, nb_cameras = matrice.shape

    zones_couvertes = np.zeros(nb_zones, dtype=bool)

    cameras_selectionnees = []

    while not np.all(zones_couvertes):

        gains = []

        for j in range(nb_cameras):

            if j in cameras_selectionnees:
                gains.append(-1)

            else:
                gain = np.sum(
                    (matrice[:, j] == 1) & (~zones_couvertes)
                )

                gains.append(gain)

        meilleure_camera = int(np.argmax(gains))

        if gains[meilleure_camera] <= 0:
            raise ValueError(
                "Impossible de couvrir toutes les zones."
            )

        cameras_selectionnees.append(meilleure_camera)

        zones_couvertes |= (
            matrice[:, meilleure_camera] == 1
        )

    temps = time.perf_counter() - debut

    return {
        "cameras": cameras_selectionnees,
        "nombre_cameras": len(cameras_selectionnees),
        "temps": temps,
        "couverture_complete": bool(np.all(zones_couvertes))
    }


# ==================================================
# 2. ALGORITHME BRANCH AND BOUND
# ==================================================

def branch_and_bound(matrice, time_limit=30):

    debut = time.perf_counter()

    matrice = np.asarray(matrice, dtype=int)

    if matrice.ndim != 2:
        raise ValueError("La matrice doit être bidimensionnelle.")

    if not np.isin(matrice, [0, 1]).all():
        raise ValueError("La matrice doit contenir uniquement 0 et 1.")

    nb_zones, nb_cameras = matrice.shape

    if nb_zones == 0 or nb_cameras == 0:
        raise ValueError("La matrice ne doit pas être vide.")

    if np.any(matrice.sum(axis=1) == 0):
        raise ValueError("Certaines zones ne sont couvertes par aucune caméra.")

    # Création des masques binaires des caméras
    camera_masks = []

    for j in range(nb_cameras):

        masque = 0

        for i in np.flatnonzero(matrice[:, j]):
            masque |= (1 << int(i))

        camera_masks.append(masque)

    couverture_complete = (1 << nb_zones) - 1

    # Solution initiale obtenue par Greedy
    solution_initiale = greedy_set_cover(matrice)

    meilleure_solution = list(solution_initiale["cameras"])

    meilleure_taille = len(meilleure_solution)

    disponibles_initial = (1 << nb_cameras) - 1

    nombre_noeuds = 0

    temps_limite_atteint = False

    def rechercher(couvert, disponibles, selection):

        nonlocal meilleure_solution
        nonlocal meilleure_taille
        nonlocal nombre_noeuds
        nonlocal temps_limite_atteint

        if time.perf_counter() - debut >= time_limit:
            temps_limite_atteint = True
            return

        nombre_noeuds += 1

        # Vérifier si toutes les zones sont couvertes
        if couvert == couverture_complete:

            if len(selection) < meilleure_taille:

                meilleure_taille = len(selection)

                meilleure_solution = selection.copy()

            return

        if len(selection) >= meilleure_taille:
            return

        non_couvertes = couverture_complete & ~couvert

        candidats = []

        gains = {}

        # Identifier les caméras utiles encore disponibles
        for j in range(nb_cameras):

            if disponibles & (1 << j):

                gain = (
                    camera_masks[j] & non_couvertes
                ).bit_count()

                if gain > 0:

                    candidats.append(j)

                    gains[j] = gain

        if not candidats:
            return

        # Calcul de la borne inférieure
        gain_max = max(gains.values())

        zones_restantes = non_couvertes.bit_count()

        borne = (
            zones_restantes + gain_max - 1
        ) // gain_max

        if len(selection) + borne >= meilleure_taille:
            return

        # Choisir une zone ayant le moins de caméras candidates
        candidats_zone = None

        temp = non_couvertes

        while temp:

            bit = temp & -temp

            cameras_zone = [
                j for j in candidats
                if camera_masks[j] & bit
            ]

            if not cameras_zone:
                return

            if (
                candidats_zone is None
                or len(cameras_zone) < len(candidats_zone)
            ):

                candidats_zone = cameras_zone

                if len(candidats_zone) == 1:
                    break

            temp ^= bit

        # Tester en premier les caméras ayant le meilleur gain
        candidats_zone.sort(
            key=lambda j: gains[j],
            reverse=True
        )

        # Partition correcte des branches
        prefix_mask = 0

        for j in candidats_zone:

            if time.perf_counter() - debut >= time_limit:

                temps_limite_atteint = True

                return

            nouveaux_disponibles = (
                disponibles & ~prefix_mask & ~(1 << j)
            )

            nouveau_couvert = (
                couvert | camera_masks[j]
            )

            rechercher(
                nouveau_couvert,
                nouveaux_disponibles,
                selection + [j]
            )

            prefix_mask |= (1 << j)

            if temps_limite_atteint:
                return

    # Lancer la recherche
    rechercher(
        0,
        disponibles_initial,
        []
    )

    temps = time.perf_counter() - debut

    # Vérification de la solution finale
    couverture = np.zeros(nb_zones, dtype=bool)

    for j in meilleure_solution:

        couverture |= matrice[:, j].astype(bool)

    if not couverture.all():

        raise RuntimeError(
            "La solution obtenue ne couvre pas toutes les zones."
        )

    return {
        "cameras": meilleure_solution,
        "nombre_cameras": len(meilleure_solution),
        "temps": temps,
        "optimal": not temps_limite_atteint,
        "noeuds_explores": nombre_noeuds,
        "couverture_complete": bool(couverture.all())
    }


def genetic_algorithm(
    matrice,
    population_size=100,
    generations=200,
    mutation_rate=0.02,
    seed=42
):
    import numpy as np
    import time

    debut = time.perf_counter()

    matrice = np.asarray(matrice, dtype=int)

    if matrice.ndim != 2 or not np.isin(matrice, [0, 1]).all():
        raise ValueError("La matrice doit contenir uniquement 0 et 1.")

    nb_zones, nb_cameras = matrice.shape

    if nb_zones == 0 or nb_cameras == 0:
        raise ValueError("La matrice ne doit pas être vide.")

    if np.any(matrice.sum(axis=1) == 0):
        raise ValueError("Certaines zones ne sont couvertes par aucune caméra.")

    if population_size < 2 or generations < 1:
        raise ValueError("Paramètres de population ou générations invalides.")

    rng = np.random.default_rng(seed)

    # Fonction d'évaluation d'une solution
    def evaluer(individu):
        couverture = matrice @ individu

        zones_non_couvertes = np.sum(couverture == 0)

        nombre_cameras = np.sum(individu)

        # Pénalité pour les zones non couvertes
        return nombre_cameras + nb_cameras * zones_non_couvertes

    # Création de la population initiale
    population = rng.integers(
        0, 2,
        size=(population_size, nb_cameras)
    )

    # Ajouter une solution Greedy dans la population
    solution_greedy = np.zeros(nb_cameras, dtype=int)

    resultat_greedy = greedy_set_cover(matrice)

    solution_greedy[resultat_greedy["cameras"]] = 1

    population[0] = solution_greedy

    meilleure_solution = solution_greedy.copy()
    meilleur_score = evaluer(meilleure_solution)

    # Évolution de la population
    for generation in range(generations):

        scores = np.array([
            evaluer(individu) for individu in population
        ])

        # Trier les individus selon leur score
        ordre = np.argsort(scores)

        population = population[ordre]
        scores = scores[ordre]

        # Mise à jour de la meilleure solution
        if scores[0] < meilleur_score:
            meilleure_solution = population[0].copy()
            meilleur_score = scores[0]

        # Él itisme : conserver les meilleurs individus
        nouvelle_population = [
            population[0].copy(),
            population[1].copy()
        ]

        # Sélection par tournoi
        while len(nouvelle_population) < population_size:

            candidats = rng.choice(
                population_size,
                size=3,
                replace=False
            )

            parent1 = population[
                candidats[np.argmin(scores[candidats])]
            ]

            candidats = rng.choice(
                population_size,
                size=3,
                replace=False
            )

            parent2 = population[
                candidats[np.argmin(scores[candidats])]
            ]

            # Croisement
            point = rng.integers(1, nb_cameras)

            enfant = np.concatenate([
                parent1[:point],
                parent2[point:]
            ])

            # Mutation
            mutations = rng.random(nb_cameras) < mutation_rate

            enfant[mutations] = 1 - enfant[mutations]

            nouvelle_population.append(enfant)

        population = np.array(nouvelle_population)

    # Vérifier la couverture de la meilleure solution
    couverture = matrice @ meilleure_solution

    zones_non_couvertes = int(np.sum(couverture == 0))

    # Réparation : compléter les zones manquantes
    while zones_non_couvertes > 0:

        gains = matrice.T @ (couverture == 0).astype(int)

        camera = int(np.argmax(gains))

        if gains[camera] == 0:
            raise RuntimeError("Couverture complète impossible.")

        meilleure_solution[camera] = 1

        couverture = matrice @ meilleure_solution

        zones_non_couvertes = int(np.sum(couverture == 0))

    cameras_selectionnees = np.flatnonzero(
        meilleure_solution
    ).tolist()

    temps = time.perf_counter() - debut

    return {
        "cameras": cameras_selectionnees,
        "nombre_cameras": len(cameras_selectionnees),
        "temps": temps,
        "couverture_complete": bool(np.all(couverture > 0)),
        "optimal": False
    }
