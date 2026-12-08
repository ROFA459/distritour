from rest_framework import serializers

from .models import Address, Shipment, ShipmentStatus, Store, Tour, TourStop


class AddressSerializer(serializers.ModelSerializer):
    class Meta:
        model = Address
        fields = '__all__'
        read_only_fields = ('user',)


class StoreSerializer(serializers.ModelSerializer):
    class Meta:
        model = Store
        fields = '__all__'
        read_only_fields = ('owner',)


class ShipmentStatusSerializer(serializers.ModelSerializer):
    class Meta:
        model = ShipmentStatus
        fields = '__all__'
        read_only_fields = ('shipment',)


class ShipmentSerializer(serializers.ModelSerializer):
    history = ShipmentStatusSerializer(many=True, read_only=True)

    class Meta:
        model = Shipment
        fields = '__all__'
        read_only_fields = ('tracking_number', 'merchant', 'created_at', 'updated_at')


class TourStopSerializer(serializers.ModelSerializer):
    shipment_detail = ShipmentSerializer(source='shipment', read_only=True)

    class Meta:
        model = TourStop
        fields = ('id', 'tour', 'shipment', 'shipment_detail', 'position', 'completed', 'completed_at')


class TourSerializer(serializers.ModelSerializer):
    stops = TourStopSerializer(many=True, read_only=True)

    class Meta:
        model = Tour
        fields = '__all__'

