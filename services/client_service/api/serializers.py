from django.db import transaction
from rest_framework import serializers

from .models import Demande, DemandeLigne, Evaluation, Notification


class LigneSerializer(serializers.ModelSerializer):
    quantite = serializers.IntegerField(min_value=1)  # RG2: strictly positive

    class Meta:
        model = DemandeLigne
        fields = ["produit", "quantite", "unite"]


class DemandeSerializer(serializers.ModelSerializer):
    lignes = LigneSerializer(many=True, allow_empty=False)  # RG2: at least one line
    distance_km = serializers.SerializerMethodField()

    class Meta:
        model = Demande
        fields = ["id", "client_id", "livreur_id", "urgence", "remarque", "lat", "lng", "statut",
                  "motif_annulation", "expire_at", "created_at", "lignes", "distance_km"]
        read_only_fields = ["client_id", "livreur_id", "statut", "motif_annulation", "expire_at", "created_at"]

    def get_distance_km(self, demande):
        return getattr(demande, "distance_km", None)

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
