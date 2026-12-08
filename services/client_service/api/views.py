from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import APIException, PermissionDenied
from rest_framework.response import Response

from .events import publier
from .models import Demande, Notification
from .serializers import DemandeSerializer, NotificationSerializer


class Conflit(APIException):
    status_code = 409
    default_detail = "Demande déjà prise ou non modifiable"


class DemandeViewSet(viewsets.ModelViewSet):
    serializer_class = DemandeSerializer

    def exiger(self, role):
        if self.request.auth["role"] != role:
            raise PermissionDenied(f"Réservé au rôle {role}")

    @property
    def uid(self):
        return int(self.request.user.id)

    def get_queryset(self):
        qs = Demande.objects.order_by("-created_at")
        if self.request.auth["role"] == "client":
            return qs.filter(client_id=self.uid)      # a client sees only his own
        return qs.filter(statut="en_attente")         # a livreur sees the open ones

    def perform_create(self, serializer):
        self.exiger("client")
        serializer.save(client_id=self.uid)

    def perform_update(self, serializer):
        self.exiger("client")
        demande = serializer.instance
        ouverte = Demande.objects.filter(pk=demande.pk, statut="en_attente")
        if serializer.validated_data and not ouverte.update(**serializer.validated_data):
            raise Conflit()
        demande.refresh_from_db()

    def perform_destroy(self, demande):
        self.exiger("client")
        supprimees, _ = Demande.objects.filter(pk=demande.pk, statut="en_attente").delete()
        if not supprimees:
            raise Conflit()

    @action(detail=False)
    def acceptees(self, request):
        self.exiger("livreur")
        qs = Demande.objects.filter(livreur_id=self.uid, statut="acceptee")
        return Response(self.get_serializer(qs, many=True).data)

    @action(detail=True, methods=["post"])
    def accepter(self, request, pk=None):
        self.exiger("livreur")
        # one atomic UPDATE: only one livreur can win
        if not Demande.objects.filter(pk=pk, statut="en_attente").update(statut="acceptee", livreur_id=self.uid):
            raise Conflit()
        publier(Demande.objects.get(pk=pk).client_id, f"Votre demande n°{pk} est acceptée")
        return Response({"detail": "Demande acceptée"})

    @action(detail=True, methods=["post"])
    def livrer(self, request, pk=None):
        self.exiger("livreur")
        if not Demande.objects.filter(pk=pk, statut="acceptee", livreur_id=self.uid).update(statut="livree"):
            raise Conflit()
        publier(Demande.objects.get(pk=pk).client_id, f"Votre demande n°{pk} est livrée")
        return Response({"detail": "Demande livrée"})


class NotificationViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = NotificationSerializer

    def get_queryset(self):
        return Notification.objects.filter(user_id=int(self.request.user.id)).order_by("-created_at")
