"""Tour algorithm check: python test_algo.py (no server needed)."""
import random
import sys
import time

sys.path.insert(0, "livreur_service")
from api.algo import cout, exact, heuristique, optimiser  # noqa: E402
from api.routing import haversine  # noqa: E402


def matrice(n):
    pts = [(36.7 + random.random() * 0.2, 3.0 + random.random() * 0.2) for _ in range(n + 1)]
    return [[haversine(a, b) for b in pts] for a in pts]


random.seed(1)
for n in (5, 7):  # heuristic is never better than the exact optimum
    d = matrice(n)
    e, h = cout(d, exact(d, n, False)), cout(d, heuristique(d, n, False))
    print(f"n={n}: exact {e:.2f} km | heuristic {h:.2f} km")
    assert e <= h + 1e-9

d = matrice(15)
t = time.time()
ordre, algo = optimiser(d, 15)
duree = time.time() - t
brut, opt = cout(d, list(range(1, 16))), cout(d, ordre)
print(f"15 stops: {algo} in {duree:.3f}s | not optimised {brut:.1f} km -> optimised {opt:.1f} km (gain {brut - opt:.1f} km)")
assert duree < 5 and opt <= brut and sorted(ordre) == list(range(1, 16))  # FP7
print("ALGO OK")
