from django.shortcuts import render
from django.utils import timezone
from django.db.models import Q
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response

from .models import Address, Shipment, ShipmentStatus, Store, Tour, TourStop
from .serializers import AddressSerializer, ShipmentSerializer, StoreSerializer, TourSerializer, TourStopSerializer


class AddressViewSet(viewsets.ModelViewSet):
    serializer_class = AddressSerializer

    def get_queryset(self):
        return Address.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class StoreViewSet(viewsets.ModelViewSet):
    serializer_class = StoreSerializer

    def get_queryset(self):
        return Store.objects.filter(owner=self.request.user)

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)


class ShipmentViewSet(viewsets.ModelViewSet):
    serializer_class = ShipmentSerializer

    def get_queryset(self):
        user = self.request.user
        if user.role in ('admin', 'driver'):
            return Shipment.objects.all()
        if user.role == 'merchant':
            return Shipment.objects.filter(merchant=user)
        return Shipment.objects.filter(Q(client=user) | Q(delivery_address__user=user))

    def perform_create(self, serializer):
        serializer.save(merchant=self.request.user)

    def perform_update(self, serializer):
        old_status = serializer.instance.status
        shipment = serializer.save()
        if shipment.status != old_status:
            ShipmentStatus.objects.create(shipment=shipment, status=shipment.status)

    @action(detail=False, methods=['get'], url_path='track/(?P<tracking_number>[^/.]+)')
    def track(self, request, tracking_number=None):
        try:
            shipment = Shipment.objects.get(tracking_number=tracking_number)
        except Shipment.DoesNotExist:
            return Response({'detail': 'Colis introuvable.'}, status=status.HTTP_404_NOT_FOUND)
        return Response(ShipmentSerializer(shipment).data)


class TourViewSet(viewsets.ModelViewSet):
    serializer_class = TourSerializer

    def get_queryset(self):
        user = self.request.user
        if user.role == 'driver':
            return Tour.objects.filter(driver=user)
        if user.role == 'admin':
            return Tour.objects.all()
        return Tour.objects.none()


class TourStopViewSet(viewsets.ModelViewSet):
    serializer_class = TourStopSerializer

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return TourStop.objects.all()
        if user.role == 'driver':
            return TourStop.objects.filter(tour__driver=user)
        return TourStop.objects.none()

    @action(detail=True, methods=['post'])
    def complete(self, request, pk=None):
        stop = self.get_object()
        stop.completed = True
        stop.completed_at = timezone.now()
        stop.save()
        stop.shipment.status = Shipment.Status.DELIVERED
        stop.shipment.save()
        ShipmentStatus.objects.create(shipment=stop.shipment, status=Shipment.Status.DELIVERED)
        return Response(TourStopSerializer(stop).data)