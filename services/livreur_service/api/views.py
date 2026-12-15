import os
import random

import requests
from django.db import IntegrityError, transaction
from django.db.models import F, Q
from rest_framework import viewsets
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.exceptions import APIException, ValidationError
from rest_framework.permissions import BasePermission
from rest_framework.response import Response

from .algo import cout, optimiser
from .models import Stock, StockMouvement
from .routing import haversine, matrice
from .serializers import CatalogueSerializer, MouvementSerializer, StockSerializer

CLIENT_URL = os.getenv("CLIENT_URL", "http://127.0.0.1:8001")
AUTH_URL = os.getenv("AUTH_URL", "http://127.0.0.1:8000")
CONSUL_URL = os.getenv("CONSUL_URL")
# shared with client_service: lets it move a distributor's stock on their behalf
SERVICE_TOKEN = os.getenv("SERVICE_TOKEN", "distritour-service-dev-seulement-2026")


def adresse_service(nom, defaut):
    """Service discovery: ask Consul for a healthy instance, fall back to the fixed URL."""
    if not CONSUL_URL:
        return defaut
    instances = requests.get(f"{CONSUL_URL}/v1/health/service/{nom}?passing", timeout=3).json()
    if not instances:
        raise requests.ConnectionError("no healthy instance")
    service = random.choice(instances)["Service"]
    return f"http://{service['Address']}:{service['Port']}"


def adresse_client():
    return adresse_service("client", CLIENT_URL)


def fiches_livreurs(request, ids=None):
    """{id: public card} of the distributors, read from auth_service with the caller's token."""
    params = {"ids": ",".join(str(i) for i in sorted(ids))} if ids else None
    try:
        r = requests.get(
            f"{adresse_service('auth', AUTH_URL)}/api/auth/livreurs/",
            headers={"Authorization": request.headers.get("Authorization", "")},
            params=params,
            timeout=5,
        )
        r.raise_for_status()
        return {int(fiche["id"]): fiche for fiche in r.json()}
    except (requests.RequestException, ValueError, KeyError, TypeError):
        return {}


class Conflit(APIException):
    status_code = 409
    default_detail = "Stock insuffisant"


class RoleMetier(BasePermission):
    """Shops and distributors only (admin has no stock)."""
    roles = ("client", "livreur")

    def has_permission(self, request, view):
        return bool(request.auth) and request.auth["role"] in self.roles


class EstLivreur(RoleMetier):
    roles = ("livreur",)


class EstLivreurOuService(BasePermission):
    """A distributor acting on their own stock, or client_service acting for them.

    A shop cancelling an accepted request must give the held quantities back, and
    its own token is not allowed to touch a distributor's stock: client_service
    then calls with the shared service token and names the `owner_id`.
    """

    def has_permission(self, request, view):
        if est_appel_interne(request):
            return True
        return bool(request.auth) and request.auth.get("role") == "livreur"


def est_appel_interne(request):
    jeton = request.headers.get("X-Service-Token", "")
    return bool(SERVICE_TOKEN) and jeton == SERVICE_TOKEN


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

    @action(detail=False, methods=["post"], permission_classes=[EstLivreurOuService])
    def reserver(self, request):
        """RG18: hold the ordered quantities on the distributor's stock, all lines or none.

        Body: {demande_id, lignes: [{produit_id, quantite}]}. Lines without a
        produit_id (free text requests) are ignored.
        """
        return Response(self._mouvementer(request, sens=-1))

    @action(detail=False, methods=["post"], permission_classes=[EstLivreurOuService])
    def liberer(self, request):
        """Give the held quantities back (request released or cancelled)."""
        return Response(self._mouvementer(request, sens=+1))

    def _proprietaire(self, request):
        if est_appel_interne(request):
            try:
                return int(request.data["owner_id"])
            except (KeyError, ValueError, TypeError):
                raise ValidationError({"owner_id": "Obligatoire pour un appel interne"})
        return int(request.user.id)

    def _mouvementer(self, request, sens):
        owner = self._proprietaire(request)
        demande_id = request.data.get("demande_id")
        lignes = request.data.get("lignes")
        if not isinstance(lignes, list):
            raise ValidationError({"lignes": "Liste obligatoire"})

        voulus = {}
        for ligne in lignes:
            if not isinstance(ligne, dict) or not ligne.get("produit_id"):
                continue  # free text line: nothing to hold
            try:
                produit_id, quantite = int(ligne["produit_id"]), int(ligne["quantite"])
            except (KeyError, ValueError, TypeError):
                raise ValidationError({"lignes": "produit_id et quantite obligatoires"})
            if quantite <= 0:
                raise ValidationError({"lignes": "Quantité strictement positive"})
            voulus[produit_id] = voulus.get(produit_id, 0) + quantite

        raison = f"{'réservation' if sens < 0 else 'libération'} demande #{demande_id}"
        touches = []
        with transaction.atomic():
            for produit_id, quantite in voulus.items():
                delta = sens * quantite
                filtre = Stock.objects.filter(pk=produit_id, owner_id=owner)
                if sens < 0:
                    filtre = filtre.filter(quantite__gte=quantite)  # RG16: never below zero
                if not filtre.update(quantite=F("quantite") + delta):
                    produit = Stock.objects.filter(pk=produit_id, owner_id=owner).first()
                    raise Conflit(
                        f"Stock insuffisant pour « {produit.produit} »: "
                        f"{produit.quantite} disponible(s) pour {quantite} demandé(s)"
                        if produit
                        else "Ce produit ne fait pas partie de votre stock"
                    )
                stock = Stock.objects.get(pk=produit_id)
                journaliser(stock, delta, raison)
                touches.append(stock)
        return {
            "detail": raison.capitalize(),
            "produits": StockSerializer(touches, many=True).data,
        }


@api_view(["GET"])
@permission_classes([RoleMetier])
def catalogue(request):
    """FP3: the products published by the distributors, as a shop sees them.

    Filters: `q` (search), `distributeur` (one distributor), `lat`/`lng` (adds the
    distance to each distributor), `disponible=0` (keep the out-of-stock lines).
    """
    produits = Stock.objects.filter(owner_role="livreur")
    if request.query_params.get("disponible") != "0":
        produits = produits.filter(quantite__gt=0)
    cherche = request.query_params.get("q", "").strip()
    if cherche:
        produits = produits.filter(produit__icontains=cherche)
    try:
        distributeur = int(request.query_params["distributeur"])
    except (KeyError, ValueError):
        distributeur = None
    if distributeur is not None:
        produits = produits.filter(owner_id=distributeur)

    depart = None
    try:
        depart = (float(request.query_params["lat"]), float(request.query_params["lng"]))
    except (KeyError, ValueError, TypeError):
        pass

    produits = list(produits.order_by("produit", "owner_id"))
    # auth ne sert plus qu'a nommer les distributeurs: s'il est injoignable on
    # renvoie quand meme le catalogue, avec des noms vides.
    fiches = fiches_livreurs(request, ids={p.owner_id for p in produits})

    lignes = []
    for produit in produits:
        fiche = fiches.get(produit.owner_id, {})
        distance = None
        if depart and fiche.get("lat") is not None and fiche.get("lng") is not None:
            distance = round(haversine(depart, (fiche["lat"], fiche["lng"])), 2)
        lignes.append({
            **CatalogueSerializer(produit).data,
            "distributeur_id": produit.owner_id,
            "distributeur_nom": fiche.get("nom", ""),
            "distributeur_tel": fiche.get("telephone", ""),
            "distributeur_vehicule": fiche.get("vehicule", ""),
            "distance_km": distance,
        })
    if depart:
        lignes.sort(key=lambda l: (l["distance_km"] is None, l["distance_km"], l["produit"]))
    return Response(lignes)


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
    stops = []
    precedent = 0
    for index in ordre:
        stop = dict(demandes[index - 1])
        stop["distance_km"] = round(d[precedent][index], 2)
        stops.append(stop)
        precedent = index
    return Response({
        "stops": stops,
        "distance_km": round(optimise, 2),
        "distance_non_optimisee_km": round(brut, 2),
        "gain_km": round(max(brut - optimise, 0), 2),
        "algorithme": algo, "source": source, "boucle": boucle, "avertissement": avertissement,
    })
