import os
import random

import requests
from rest_framework import viewsets
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import BasePermission
from rest_framework.response import Response

from .algo import optimiser, total
from .models import Stock
from .serializers import StockSerializer

CLIENT_URL = os.getenv("CLIENT_URL", "http://127.0.0.1:8001")
CONSUL_URL = os.getenv("CONSUL_URL")


def adresse_client():
    """Service discovery: ask Consul for a healthy client_service instance."""
    if not CONSUL_URL:
        return CLIENT_URL
    instances = requests.get(f"{CONSUL_URL}/v1/health/service/client?passing", timeout=3).json()
    if not instances:
        raise requests.ConnectionError("no healthy instance")
    service = random.choice(instances)["Service"]
    return f"http://{service['Address']}:{service['Port']}"


class EstLivreur(BasePermission):
    def has_permission(self, request, view):
        return bool(request.auth) and request.auth["role"] == "livreur"


class StockViewSet(viewsets.ModelViewSet):
    serializer_class = StockSerializer
    permission_classes = [EstLivreur]

    def get_queryset(self):
        return Stock.objects.filter(livreur_id=int(self.request.user.id)).order_by("produit")

    def perform_create(self, serializer):
        serializer.save(livreur_id=int(self.request.user.id))


@api_view(["GET"])
@permission_classes([EstLivreur])
def tournee(request):
    try:
        depart = {k: float(request.query_params[k]) for k in ("lat", "lng")}
    except (KeyError, ValueError):
        return Response({"detail": "lat et lng obligatoires"}, status=400)
    try:
        # ask client_service for this livreur's accepted orders (same token)
        r = requests.get(f"{adresse_client()}/api/demandes/acceptees/",
                         headers={"Authorization": request.headers["Authorization"]}, timeout=5)
        r.raise_for_status()
    except requests.RequestException:
        return Response({"detail": "client_service indisponible"}, status=502)

    ordre = optimiser(depart, r.json())
    return Response({"stops": ordre, "distance_km": round(total(depart, ordre), 2)})
