import os
import random

import requests
from django.db import IntegrityError, transaction
from django.db.models import F, Q
from rest_framework import viewsets
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import BasePermission
from rest_framework.response import Response

from .algo import cout, optimiser
from .models import Stock, StockMouvement
from .routing import matrice
from .serializers import MouvementSerializer, StockSerializer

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


class RoleMetier(BasePermission):
    """Shops and distributors only (admin has no stock)."""
    roles = ("client", "livreur")

    def has_permission(self, request, view):
        return bool(request.auth) and request.auth["role"] in self.roles


class EstLivreur(RoleMetier):
    roles = ("livreur",)


def journaliser(stock, delta, raison=""):
    StockMouvement.objects.create(stock=stock, delta=delta, quantite_apres=stock.quantite, raison=raison[:100])


class StockViewSet(viewsets.ModelViewSet):
    serializer_class = StockSerializer
    permission_classes = [RoleMetier]

    def get_queryset(self):
        owner = int(self.request.user.id)
        role = self.request.auth["role"]
        if role == "livreur":
            # Classify stock created before owner_role existed using its authenticated owner.
            Stock.objects.filter(owner_id=owner, owner_role="client").update(
                owner_role="livreur"
            )
        if self.action == "list" and role == "client":
            qs = Stock.objects.filter(
                Q(owner_id=owner, owner_role=role) | Q(owner_role="livreur")
            )
        else:
            qs = Stock.objects.filter(owner_id=owner, owner_role=role)
        qs = qs.order_by("produit")
        if self.request.query_params.get("faible"):
            qs = qs.filter(quantite__lte=F("seuil_min"))
        return qs

    @transaction.atomic
    def perform_create(self, serializer):
        owner = int(self.request.user.id)
        role = self.request.auth["role"]
        if Stock.objects.filter(
            owner_id=owner,
            owner_role=role,
            produit__iexact=serializer.validated_data["produit"],
        ).exists():
            raise ValidationError({"produit": "Produit déjà enregistré: modifiez-le au lieu de créer un doublon"})
        stock = serializer.save(owner_id=owner, owner_role=role)
        journaliser(stock, stock.quantite, "création")

    @transaction.atomic
    def perform_update(self, serializer):
        avant = serializer.instance.quantite
        try:
            stock = serializer.save()
        except IntegrityError:
            raise ValidationError({"produit": "Nom déjà utilisé"})
        if stock.quantite != avant:
            journaliser(stock, stock.quantite - avant, "modification manuelle")

    @action(detail=True, methods=["post"])
    def ajuster(self, request, pk=None):
        """Add / remove quantity after a delivery: {delta: -5, raison: "livraison 12"}."""
        stock = self.get_object()
        try:
            delta = int(request.data["delta"])
        except (KeyError, ValueError, TypeError):
            raise ValidationError({"delta": "Entier obligatoire"})
        with transaction.atomic():
            # atomic: refuses to go below zero (RG16)
            if not Stock.objects.filter(pk=stock.pk, quantite__gte=-delta).update(quantite=F("quantite") + delta):
                raise ValidationError({"delta": "Quantité insuffisante en stock"})
            stock.refresh_from_db()
            journaliser(stock, delta, str(request.data.get("raison", "")))
        return Response(self.get_serializer(stock).data)

    @action(detail=True)
    def mouvements(self, request, pk=None):
        return Response(MouvementSerializer(self.get_object().mouvements.order_by("-id"), many=True).data)


@api_view(["GET"])
@permission_classes([EstLivreur])
def tournee(request):
    """FP7: optimal visiting order of the accepted requests + comparison with the unoptimised order."""
    try:
        depart = (float(request.query_params["lat"]), float(request.query_params["lng"]))
    except (KeyError, ValueError):
        return Response({"detail": "lat et lng obligatoires"}, status=400)
    boucle = request.query_params.get("boucle") in ("1", "true")
    try:
        # accepted orders of this livreur, asked to client_service with the same token
        r = requests.get(f"{adresse_client()}/api/demandes/acceptees/",
                         headers={"Authorization": request.headers["Authorization"]}, timeout=5)
        r.raise_for_status()
    except requests.RequestException:
        return Response({"detail": "client_service indisponible"}, status=502)
    demandes = r.json()

    points = [depart] + [(d["lat"], d["lng"]) for d in demandes]
    d, source, avertissement = matrice(points)
    n = len(demandes)
    ordre, algo = optimiser(d, n, boucle)
    optimise = cout(d, ordre, boucle)
    brut = cout(d, list(range(1, n + 1)), boucle)  # order of acceptance
    return Response({
        "stops": [demandes[i - 1] for i in ordre],
        "distance_km": round(optimise, 2),
        "distance_non_optimisee_km": round(brut, 2),
        "gain_km": round(max(brut - optimise, 0), 2),
        "algorithme": algo, "source": source, "boucle": boucle, "avertissement": avertissement,
    })
