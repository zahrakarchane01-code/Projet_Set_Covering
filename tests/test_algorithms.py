import numpy as np
import pytest

from Python.algorithms import (
    greedy_set_cover,
    branch_and_bound,
    genetic_algorithm
)


@pytest.fixture
def matrice():
    return np.array([
        [1, 1, 0],
        [1, 0, 1],
        [0, 1, 1]
    ])


def verifier_couverture(matrice, resultat):
    cameras = resultat["cameras"]

    assert len(cameras) == resultat["nombre_cameras"]
    assert len(cameras) > 0
    assert all(0 <= c < matrice.shape[1] for c in cameras)

    couverture = matrice[:, cameras].sum(axis=1)
    assert np.all(couverture > 0)
    assert resultat["couverture_complete"] is True
    assert resultat["temps"] >= 0


def test_greedy_couvre_toutes_les_zones(matrice):
    resultat = greedy_set_cover(matrice)
    verifier_couverture(matrice, resultat)


def test_greedy_refuse_une_couverture_impossible():
    matrice_invalide = np.array([
        [1, 0],
        [0, 0]
    ])

    with pytest.raises(ValueError):
        greedy_set_cover(matrice_invalide)


def test_branch_and_bound_couvre_toutes_les_zones(matrice):
    resultat = branch_and_bound(matrice, time_limit=5)
    verifier_couverture(matrice, resultat)


def test_branch_and_bound_refuse_une_zone_non_couverte():
    matrice_invalide = np.array([
        [1, 0],
        [0, 0]
    ])

    with pytest.raises(ValueError):
        branch_and_bound(matrice_invalide)


def test_genetic_couvre_toutes_les_zones(matrice):
    resultat = genetic_algorithm(
        matrice,
        population_size=10,
        generations=5,
        seed=42
    )

    verifier_couverture(matrice, resultat)


def test_genetic_refuse_une_zone_non_couverte():
    matrice_invalide = np.array([
        [1, 0],
        [0, 0]
    ])

    with pytest.raises(ValueError):
        genetic_algorithm(
            matrice_invalide,
            population_size=10,
            generations=5
        )
