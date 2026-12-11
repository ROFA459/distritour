"""Tour optimisation on a distance matrix. Index 0 = start point, 1..n = shops."""
from itertools import combinations


def cout(d, ordre, boucle=False):
    pos, total = 0, 0.0
    for i in ordre:
        total += d[pos][i]
        pos = i
    return total + (d[pos][0] if boucle else 0.0)


def exact(d, n, boucle):
    """Held-Karp dynamic programming, optimal, for n <= 8."""
    INF = float("inf")
    dp = [[INF] * n for _ in range(1 << n)]
    parent = [[-1] * n for _ in range(1 << n)]
    for j in range(n):
        dp[1 << j][j] = d[0][j + 1]
    for mask in range(1, 1 << n):
        for j in range(n):
            if not mask & (1 << j) or dp[mask][j] == INF:
                continue
            for k in range(n):
                if mask & (1 << k):
                    continue
                nouveau = dp[mask][j] + d[j + 1][k + 1]
                suivant = mask | (1 << k)
                if nouveau < dp[suivant][k]:
                    dp[suivant][k], parent[suivant][k] = nouveau, j
    plein = (1 << n) - 1
    fin = min(range(n), key=lambda j: dp[plein][j] + (d[j + 1][0] if boucle else 0))
    ordre, mask, j = [], plein, fin
    while j != -1:
        ordre.append(j + 1)
        mask, j = mask ^ (1 << j), parent[mask][j]
    return ordre[::-1]


def heuristique(d, n, boucle):
    """Nearest neighbour, then 2-opt improvement."""
    restants, ordre, pos = set(range(1, n + 1)), [], 0
    while restants:
        pos = min(restants, key=lambda i: d[pos][i])
        restants.remove(pos)
        ordre.append(pos)
    meilleur = cout(d, ordre, boucle)
    ameliore = True
    while ameliore:
        ameliore = False
        for i, j in combinations(range(n + 1), 2):
            if j - i < 2:
                continue
            essai = ordre[:i] + ordre[i:j][::-1] + ordre[j:]
            c = cout(d, essai, boucle)
            if c < meilleur - 1e-9:
                ordre, meilleur, ameliore = essai, c, True
    return ordre


def optimiser(d, n, boucle=False):
    """Returns (order of shop indexes, algorithm name)."""
    if n == 0:
        return [], "aucun"
    if n == 1:
        return [1], "direct"
    if n <= 8:
        return exact(d, n, boucle), "exact"
    return heuristique(d, n, boucle), "plus-proche-voisin+2-opt"
