from django.db import transaction
from rest_framework import serializers

from .models import Demande, DemandeLigne, Evaluation, Notification


class LigneSerializer(serializers.ModelSerializer):
    quantite = serializers.IntegerField(min_value=1)  # RG2: strictly positive
    produit_id = serializers.IntegerField(required=False, allow_null=True)

    class Meta:
        model = DemandeLigne
        fields = ["produit", "produit_id", "quantite", "unite"]


class DemandeSerializer(serializers.ModelSerializer):
    lignes = LigneSerializer(many=True, allow_empty=False)  # RG2: at least one line
    distance_km = serializers.SerializerMethodField()
    evaluee = serializers.SerializerMethodField()

    class Meta:
        model = Demande
        fields = [
            "id", "client_id", "livreur_id", "distributeur_id", "commerce_nom",
            "commerce_adresse", "commerce_tel", "livreur_nom", "livreur_tel",
            "livreur_vehicule", "urgence", "remarque", "lat", "lng", "statut",
            "motif_annulation", "expire_at", "created_at", "lignes",
            "distance_km", "evaluee",
        ]
        read_only_fields = [
            "client_id", "livreur_id", "commerce_nom", "commerce_adresse",
            "commerce_tel", "livreur_nom", "livreur_tel", "livreur_vehicule",
            "statut", "motif_annulation", "expire_at", "created_at",
        ]

    def get_distance_km(self, demande):
        return getattr(demande, "distance_km", None)

    @staticmethod
    def _uid(request):
        """The token carries the id as a string: compare integers, not types."""
        try:
            return int(request.user.id)
        except (AttributeError, TypeError, ValueError):
            return None

    def get_evaluee(self, demande):
        request = self.context.get("request")
        return bool(
            request
            and Evaluation.objects.filter(
                demande=demande,
                auteur_id=self._uid(request),
            ).exists()
        )

    def to_representation(self, demande):
        data = super().to_representation(demande)
        request = self.context.get("request")
        role = request.auth.get("role") if request and request.auth else None
        uid = self._uid(request) if request else None
        if role == "livreur":
            data.pop("livreur_nom", None)
            data.pop("livreur_tel", None)
            data.pop("livreur_vehicule", None)
            if demande.livreur_id != uid:
                data.pop("commerce_tel", None)
        elif role == "client" and demande.client_id != uid:
            data.pop("livreur_nom", None)
            data.pop("livreur_tel", None)
            data.pop("livreur_vehicule", None)
        return data

    def validate(self, data):
        lignes = data.get("lignes") or []
        if any(l.get("produit_id") for l in lignes) and not data.get("distributeur_id"):
            raise serializers.ValidationError(
                {"distributeur_id": "Obligatoire pour une demande issue d'un catalogue"}
            )
        return data

    def validate_lat(self, lat):
        if not -90 <= lat <= 90:
            raise serializers.ValidationError("Latitude invalide")
        return lat

    def validate_lng(self, lng):
        if not -180 <= lng <= 180:
            raise serializers.ValidationError("Longitude invalide")
        return lng

    @transaction.atomic
    def create(self, data):
        lignes = data.pop("lignes")
        demande = Demande.objects.create(**data)
        DemandeLigne.objects.bulk_create([DemandeLigne(demande=demande, **l) for l in lignes])
        return demande

    @transaction.atomic
    def update(self, demande, data):
        lignes = data.pop("lignes", None)
        for champ, valeur in data.items():
            setattr(demande, champ, valeur)
        demande.save()
        if lignes is not None:  # the new list replaces the old one
            demande.lignes.all().delete()
            DemandeLigne.objects.bulk_create([DemandeLigne(demande=demande, **l) for l in lignes])
        return demande


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = "__all__"


class EvaluationSerializer(serializers.ModelSerializer):
    note = serializers.IntegerField(min_value=1, max_value=5)

    class Meta:
        model = Evaluation
        fields = ["id", "note", "commentaire", "demande", "auteur_id", "cible_id", "created_at"]
        read_only_fields = ["demande", "auteur_id", "cible_id", "created_at"]
