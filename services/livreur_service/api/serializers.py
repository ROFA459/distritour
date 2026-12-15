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
            "unite",
            "quantite",
            "seuil_min",
            "faible",
        ]
        read_only_fields = ["owner_id", "owner_role"]


class CatalogueSerializer(serializers.ModelSerializer):
    """What a shop sees of a distributor's product: no alert threshold."""

    class Meta:
        model = Stock
        fields = ["id", "produit", "description", "unite", "quantite"]


class MouvementSerializer(serializers.ModelSerializer):
    class Meta:
        model = StockMouvement
        fields = ["id", "delta", "quantite_apres", "raison", "created_at"]
