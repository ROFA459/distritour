from rest_framework import serializers

from .models import Stock, StockMouvement


class StockSerializer(serializers.ModelSerializer):
    faible = serializers.BooleanField(read_only=True)  # low-stock alert

    class Meta:
        model = Stock
        fields = [
            "id",
            "owner_id",
            "owner_role",
            "produit",
            "description",
            "quantite",
            "seuil_min",
            "faible",
        ]
        read_only_fields = ["owner_id", "owner_role"]


class MouvementSerializer(serializers.ModelSerializer):
    class Meta:
        model = StockMouvement
        fields = ["id", "delta", "quantite_apres", "raison", "created_at"]
