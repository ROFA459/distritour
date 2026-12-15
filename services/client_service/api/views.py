from datetime import timedelta

from django.db import IntegrityError
from django.db import transaction
from django.db.models import Avg, Count, Q
from django.utils import timezone
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import APIException, PermissionDenied
from rest_framework.response import Response

from .events import publier
from .models import Demande, DriverCapacityLock, Evaluation, Notification
from .serializers import DemandeSerializer, EvaluationSerializer, NotificationSerializer
from .services import (
    DUREE_EXPIRATION_H,
    MAX_DEMANDES,
    distance_km,
    expirer,
    liberer_stock,
    profil_auth,
    reserver_stock,
)

ACTIFS = ("acceptee", "en_cours")


class Conflit(APIException):
    status_code = 409
    default_detail = "Demande déjà prise ou non modifiable"


class DemandeViewSet(viewsets.ModelViewSet):
    serializer_class = DemandeSerializer

    # ---------- helpers ----------
    @property
    def role(self):
        return self.request.auth["role"]

    @property
    def uid(self):
        return int(self.request.user.id)

    def exiger(self, role):
        if self.role != role:
            raise PermissionDenied(f"Réservé au rôle {role}")

    @staticmethod
    def _nom(profile):
        """first_name is often empty: fall back to the account name."""
        complet = f"{profile.get('first_name') or ''} {profile.get('last_name') or ''}".strip()
        return (complet or profile.get("username") or "")[:100]

    def get_queryset(self):
        qs = Demande.objects.prefetch_related("lignes").order_by("-created_at")
        if self.role == "client":
            qs = qs.filter(client_id=self.uid)                    # a shop sees only its own
            statut = self.request.query_params.get("statut")
            return qs.filter(statut=statut) if statut else qs
        if self.role == "livreur":
            # open requests nobody addressed + everything addressed to me or taken by me
            return qs.filter(
                Q(statut="en_attente", distributeur_id__isnull=True)
                | Q(distributeur_id=self.uid)
                | Q(livreur_id=self.uid)
            )
        return qs.none()

    # ---------- CRUD ----------
    def list(self, request, *args, **kwargs):
        expirer()
        if self.role != "livreur":
            return super().list(request, *args, **kwargs)
        # FP4: open requests inside the radius, nearest first
        try:
            lat, lng = float(request.query_params["lat"]), float(request.query_params["lng"])
            rayon = min(max(float(request.query_params.get("rayon", 10)), 1), 50)
        except (KeyError, ValueError):
            return Response({"detail": "lat et lng obligatoires"}, status=400)
        proches = []
        ouvertes = Demande.objects.filter(statut="en_attente").prefetch_related("lignes")
        for d in ouvertes:
            km = distance_km(lat, lng, d.lat, d.lng)
            d.distance_km = round(km, 2)
            # a request addressed to me stays visible whatever the distance,
            # the others only inside my radius and only if nobody was addressed
            if d.distributeur_id == self.uid or (d.distributeur_id is None and km <= rayon):
                proches.append(d)
        proches.sort(key=lambda d: d.distance_km)
        return Response(self.get_serializer(proches, many=True).data)

    def perform_create(self, serializer):
        self.exiger("client")
        profile = profil_auth(self.request)
        serializer.save(
            client_id=self.uid,
            expire_at=timezone.now() + timedelta(hours=DUREE_EXPIRATION_H),
            commerce_nom=profile.get("nom_commerce") or self._nom(profile),
            commerce_adresse=profile.get("adresse", ""),
            commerce_tel=profile.get("telephone", ""),
        )

    def perform_update(self, serializer):
        self.exiger("client")
        if not Demande.objects.filter(pk=serializer.instance.pk, statut="en_attente").exists():
            raise Conflit("Modification impossible après acceptation")
        serializer.save()

    def perform_destroy(self, demande):
        """DELETE = cancel an open request (kept in the history)."""
        self.exiger("client")
        if not Demande.objects.filter(pk=demande.pk, client_id=self.uid, statut="en_attente").update(statut="annulee"):
            raise Conflit("Utiliser /annuler/ avec un motif après acceptation")

    # ---------- livreur ----------
    @action(detail=False)
    def acceptees(self, request):
        self.exiger("livreur")
        qs = Demande.objects.filter(livreur_id=self.uid, statut__in=ACTIFS).prefetch_related("lignes").order_by("id")
        return Response(self.get_serializer(qs, many=True).data)

    @action(detail=True, methods=["post"])
    def accepter(self, request, pk=None):
        self.exiger("livreur")
        cible = Demande.objects.filter(pk=pk).values_list("distributeur_id", flat=True).first()
        if cible is not None and cible != self.uid:
            raise PermissionDenied("Cette demande est adressée à un autre distributeur")
        profile = profil_auth(request)
        with transaction.atomic():
            DriverCapacityLock.objects.get_or_create(livreur_id=self.uid)
            DriverCapacityLock.objects.select_for_update().get(livreur_id=self.uid)
            if Demande.objects.filter(
                livreur_id=self.uid,
                statut__in=ACTIFS,
            ).count() >= MAX_DEMANDES:
                raise Conflit("Limite de capacité atteinte")
            updated = Demande.objects.filter(
                Q(distributeur_id__isnull=True) | Q(distributeur_id=self.uid),
                pk=pk,
                statut="en_attente",
                expire_at__gt=timezone.now(),
            ).update(
                statut="acceptee",
                livreur_id=self.uid,
                livreur_nom=self._nom(profile),
                livreur_tel=profile.get("telephone", ""),
                livreur_vehicule=profile.get("vehicule", ""),
            )
            if not updated:
                raise Conflit("Demande déjà prise")

        # FP5: hold the ordered quantities. If the stock no longer covers them the
        # acceptance is undone so the shop keeps an open request.
        demande = Demande.objects.prefetch_related("lignes").get(pk=pk)
        try:
            reserver_stock(request, demande, self.uid)
        except APIException:
            Demande.objects.filter(pk=pk, livreur_id=self.uid, statut="acceptee").update(
                statut="en_attente", livreur_id=None, livreur_nom="",
                livreur_tel="", livreur_vehicule="",
            )
            raise
        publier(demande.client_id, f"Votre demande n°{pk} est acceptée")
        return Response({
            "detail": "Demande acceptée",
            "actives": Demande.objects.filter(
                livreur_id=self.uid,
                statut__in=ACTIFS,
            ).count(),
            "max_demandes": MAX_DEMANDES,
        })

    @action(detail=False, methods=["get"])
    def capacite(self, request):
        self.exiger("livreur")
        active_count = Demande.objects.filter(
            livreur_id=self.uid,
            statut__in=ACTIFS,
        ).count()
        return Response({"actives": active_count, "max_demandes": MAX_DEMANDES})

    @action(detail=True, methods=["post"])
    def liberer(self, request, pk=None):
        """The livreur gives the request back (before the tour starts)."""
        self.exiger("livreur")
        demande = Demande.objects.prefetch_related("lignes").filter(
            pk=pk, statut="acceptee", livreur_id=self.uid).first()
        if not demande or not Demande.objects.filter(
                pk=pk, statut="acceptee", livreur_id=self.uid).update(
                statut="en_attente", livreur_id=None, livreur_nom="",
                livreur_tel="", livreur_vehicule=""):
            raise Conflit("Libération impossible")
        liberer_stock(request, demande, self.uid)  # the held quantities come back
        publier(demande.client_id, f"Votre demande n°{pk} est de nouveau en attente")
        return Response({"detail": "Demande libérée"})

    @action(detail=False, methods=["post"])
    def demarrer(self, request):
        """Start the tour: every accepted request becomes 'en_cours'."""
        self.exiger("livreur")
        ids = list(Demande.objects.filter(livreur_id=self.uid, statut="acceptee").values_list("id", "client_id"))
        for pk, client_id in ids:
            if Demande.objects.filter(pk=pk, statut="acceptee", livreur_id=self.uid).update(statut="en_cours"):
                publier(client_id, f"Le distributeur est parti en tournée (demande n°{pk})")
        return Response({"demarrees": len(ids)})

    @action(detail=True, methods=["post"])
    def livrer(self, request, pk=None):
        self.exiger("livreur")
        if not Demande.objects.filter(pk=pk, statut__in=ACTIFS, livreur_id=self.uid).update(statut="livree"):
            raise Conflit("Livraison impossible")
        publier(Demande.objects.get(pk=pk).client_id, f"Votre demande n°{pk} est livrée")
        return Response({"detail": "Demande livrée"})

    # ---------- client ----------
    @action(detail=True, methods=["post"])
    def annuler(self, request, pk=None):
        """RG7: free while open; after acceptance a reason is required and the livreur is told."""
        self.exiger("client")
        mine = Demande.objects.filter(pk=pk, client_id=self.uid)
        if mine.filter(statut="en_attente").update(statut="annulee"):
            return Response({"detail": "Demande annulée"})
        motif = str(request.data.get("motif", "")).strip()
        if not motif:
            return Response({"detail": "Un motif est obligatoire après acceptation"}, status=400)
        demande = mine.prefetch_related("lignes").first()
        livreur_id = demande.livreur_id if demande else None
        if not mine.filter(statut__in=ACTIFS).update(statut="annulee", motif_annulation=motif[:300]):
            raise Conflit("Annulation impossible")
        if livreur_id:
            liberer_stock(request, demande, livreur_id)  # the held quantities come back
            publier(livreur_id, f"La demande n°{pk} a été annulée: {motif[:100]}")
        return Response({"detail": "Demande annulée"})

    # ---------- both ----------
    @action(detail=False)
    def historique(self, request):
        if self.role == "client":
            qs = Demande.objects.filter(client_id=self.uid, statut__in=("livree", "annulee", "expiree"))
        else:
            self.exiger("livreur")
            qs = Demande.objects.filter(livreur_id=self.uid, statut__in=("livree", "annulee"))
        return Response(self.get_serializer(qs.prefetch_related("lignes").order_by("-created_at"), many=True).data)

    @action(detail=False)
    def stats(self, request):
        """Counters per status, optionally limited to a calendar period."""
        champ = "client_id" if self.role == "client" else "livreur_id"
        periode = request.query_params.get("period")
        now = timezone.now()
        debut = None
        if periode == "week":
            debut = now - timedelta(days=7)
        elif periode == "month":
            debut = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
        elif periode == "year":
            debut = now.replace(month=1, day=1, hour=0, minute=0, second=0, microsecond=0)
        elif periode not in (None, "", "all"):
            return Response({"detail": "period doit être week, month, year ou all"}, status=400)

        demandes = Demande.objects.filter(**{champ: self.uid})
        if debut is not None:
            demandes = demandes.filter(created_at__gte=debut)
        lignes = demandes.values("statut").annotate(n=Count("id"))
        return Response({
            "period": periode or "all",
            "since": debut.isoformat() if debut else None,
            **{l["statut"]: l["n"] for l in lignes},
        })

    @action(detail=False, methods=["get"])
    def evaluations(self, request):
        qs = Evaluation.objects.filter(cible_id=self.uid).order_by("-created_at")
        return Response({
            "moyenne": qs.aggregate(moyenne=Avg("note"))["moyenne"],
            "total": qs.count(),
            "evaluations": EvaluationSerializer(qs, many=True).data,
        })

    @action(detail=True, methods=["post"])
    def evaluer(self, request, pk=None):
        """FP11 / RG11: after a validated delivery, once per party."""
        serializer = EvaluationSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        d = Demande.objects.filter(pk=pk, statut="livree").first()
        if not d or self.uid not in (d.client_id, d.livreur_id):
            raise Conflit("Évaluation possible seulement après une livraison validée")
        cible = d.livreur_id if self.uid == d.client_id else d.client_id
        try:
            serializer.save(demande=d, auteur_id=self.uid, cible_id=cible)
        except IntegrityError:
            raise Conflit("Déjà évalué")
        return Response(serializer.data, status=201)


class NotificationViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = NotificationSerializer

    def get_queryset(self):
        return Notification.objects.filter(user_id=int(self.request.user.id)).order_by("-created_at")

    @action(detail=True, methods=["post"])
    def lire(self, request, pk=None):
        n = self.get_object()
        n.lue = True
        n.save(update_fields=["lue"])
        return Response(self.get_serializer(n).data)
