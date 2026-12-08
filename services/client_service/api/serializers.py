from rest_framework import serializers

from .models import Demande, Notification


class DemandeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Demande
        fields = "__all__"
        read_only_fields = ["client_id", "livreur_id", "statut"]


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = "__all__"
