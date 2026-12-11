import os
from math import asin, cos, radians, sin, sqrt

from django.utils import timezone

from .events import publier
from .models import Demande

DUREE_EXPIRATION_H = float(os.getenv("DUREE_EXPIRATION_H", "24"))  # RG8
MAX_DEMANDES = int(os.getenv("MAX_DEMANDES", "20"))                # RG6


def distance_km(lat1, lng1, lat2, lng2):  # Haversine
    lat1, lng1, lat2, lng2 = map(radians, (lat1, lng1, lat2, lng2))
    h = sin((lat2 - lat1) / 2) ** 2 + cos(lat1) * cos(lat2) * sin((lng2 - lng1) / 2) ** 2
    return 2 * 6371 * asin(sqrt(h))


def expirer():
    """RG8: open requests past their deadline become 'expiree' and the shop is told."""
    perimees = list(Demande.objects.filter(statut="en_attente", expire_at__lt=timezone.now())
                    .values_list("id", "client_id"))
    for pk, client_id in perimees:
        if Demande.objects.filter(pk=pk, statut="en_attente").update(statut="expiree"):
            publier(client_id, f"Votre demande n°{pk} a expiré")
    return len(perimees)
