"""Distance matrix. External service (OSRM) isolated here so it can be replaced (cahier 3.2)."""
import os
from math import asin, cos, radians, sin, sqrt

import requests

OSRM_URL = os.getenv("OSRM_URL", "https://router.project-osrm.org")  # empty = disabled


def haversine(a, b):
    lat1, lng1, lat2, lng2 = map(radians, (a[0], a[1], b[0], b[1]))
    h = sin((lat2 - lat1) / 2) ** 2 + cos(lat1) * cos(lat2) * sin((lng2 - lng1) / 2) ** 2
    return 2 * 6371 * asin(sqrt(h))


def matrice(points):
    """points = [(lat, lng), ...] -> (km matrix, source, warning)."""
    if OSRM_URL and len(points) > 1:
        try:
            coords = ";".join(f"{lng},{lat}" for lat, lng in points)
            r = requests.get(f"{OSRM_URL}/table/v1/driving/{coords}", params={"annotations": "distance"}, timeout=3)
            r.raise_for_status()
            m = r.json()["distances"]
            if all(v is not None for ligne in m for v in ligne):
                return [[v / 1000 for v in ligne] for ligne in m], "osrm", None
        except (requests.RequestException, KeyError, ValueError):
            pass
        avertissement = "Service d'itinéraires indisponible: distances à vol d'oiseau"
    else:
        avertissement = None
    return [[haversine(a, b) for b in points] for a in points], "haversine", avertissement
