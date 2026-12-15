import os
from math import asin, cos, radians, sin, sqrt

import requests
from django.utils import timezone
from rest_framework.exceptions import APIException

from .events import publier
from .models import Demande

DUREE_EXPIRATION_H = float(os.getenv("DUREE_EXPIRATION_H", "24"))  # RG8
MAX_DEMANDES = int(os.getenv("MAX_DEMANDES", "20"))                # RG6
AUTH_URL = os.getenv("AUTH_URL", "http://127.0.0.1:8000")
LIVREUR_URL = os.getenv("LIVREUR_URL", "http://127.0.0.1:8002")
CONSUL_URL = os.getenv("CONSUL_URL")
# shared with livreur_service: lets this service move a distributor's stock
SERVICE_TOKEN = os.getenv("SERVICE_TOKEN", "distritour-service-dev-seulement-2026")


class AuthServiceUnavailable(APIException):
    status_code = 502


class StockServiceUnavailable(APIException):
    status_code = 502


class StockInsuffisant(APIException):
    status_code = 409
    default_detail = "Stock insuffisant chez le distributeur"


def adresse_service(nom, defaut):
    """Service discovery: ask Consul for a healthy instance, fall back to the fixed URL."""
    if not CONSUL_URL:
        return defaut
    response = requests.get(f"{CONSUL_URL}/v1/health/service/{nom}?passing", timeout=3)
    response.raise_for_status()
    instances = response.json()
    if not instances:
        raise requests.ConnectionError(f"{nom} service indisponible")
    service = instances[0]["Service"]
    return f"http://{service['Address']}:{service['Port']}"


def _mouvementer_stock(request, demande, chemin, owner_id):
    """Ask livreur_service to hold (or give back) the ordered quantities.

    Free text requests (no produit_id on any line) need no stock movement.
    The shared service token is needed because a shop cancelling its request
    also has to give the distributor's quantities back.
    """
    lignes = [
        {"produit_id": l.produit_id, "quantite": l.quantite}
        for l in demande.lignes.all()
        if l.produit_id
    ]
    if not lignes or not owner_id:
        return None
    try:
        response = requests.post(
            f"{adresse_service('livreur', LIVREUR_URL)}/api/stock/{chemin}/",
            headers={
                "Authorization": request.headers.get("Authorization", ""),
                "X-Service-Token": SERVICE_TOKEN,
            },
            json={"demande_id": demande.id, "owner_id": owner_id, "lignes": lignes},
            timeout=5,
        )
    except requests.RequestException as error:
        raise StockServiceUnavailable(
            detail=f"Service de stock injoignable: {error}"
        ) from error
    if response.status_code >= 400:
        detail = "Stock insuffisant chez le distributeur"
        try:
            data = response.json()
            detail = data.get("detail") or detail
        except ValueError:
            pass
        if response.status_code >= 500:
            raise StockServiceUnavailable(detail=detail)
        raise StockInsuffisant(detail=detail)
    return response.json()


def reserver_stock(request, demande, owner_id):
    """RG18: hold the quantities on the distributor's stock when accepting."""
    return _mouvementer_stock(request, demande, "reserver", owner_id)


def liberer_stock(request, demande, owner_id):
    """Give the held quantities back when the request leaves the distributor."""
    return _mouvementer_stock(request, demande, "liberer", owner_id)


def profil_auth(request):
    try:
        base_url = adresse_service("auth", AUTH_URL)
        response = requests.get(
            f"{base_url}/api/auth/me/",
            headers={"Authorization": request.headers.get("Authorization", "")},
            timeout=5,
        )
        response.raise_for_status()
        data = response.json()
        if not isinstance(data, dict):
            raise ValueError("profil auth invalide")
        return data
    except (requests.RequestException, ValueError, KeyError) as error:
        raise AuthServiceUnavailable(
            detail=f"Impossible de charger le profil du compte: {error}"
        ) from error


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
