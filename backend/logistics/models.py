from django.conf import settings
from django.db import models
from django.utils import timezone


class Store(models.Model):
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='stores')
    name = models.CharField(max_length=150)
    phone = models.CharField(max_length=30, blank=True)
    address = models.CharField(max_length=255, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.name


class Address(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='addresses')
    label = models.CharField(max_length=80, default='Adresse')
    recipient_name = models.CharField(max_length=150)
    phone = models.CharField(max_length=30)
    street = models.CharField(max_length=255)
    city = models.CharField(max_length=100)
    wilaya = models.CharField(max_length=100, blank=True)
    is_default = models.BooleanField(default=False)

    def __str__(self):
        return f'{self.label} - {self.city}'


class Shipment(models.Model):
    class Status(models.TextChoices):
        CREATED = 'created', 'Créé'
        PICKUP_REQUESTED = 'pickup_requested', 'Ramassage demandé'
        PICKED_UP = 'picked_up', 'Ramassé'
        IN_TRANSIT = 'in_transit', 'En transit'
        OUT_FOR_DELIVERY = 'out_for_delivery', 'En livraison'
        DELIVERED = 'delivered', 'Livré'
        RETURNED = 'returned', 'Retourné'
        CANCELLED = 'cancelled', 'Annulé'

    tracking_number = models.CharField(max_length=40, unique=True, editable=False)
    merchant = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name='shipments')
    store = models.ForeignKey(Store, on_delete=models.SET_NULL, null=True, blank=True, related_name='shipments')
    client = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name='orders')
    delivery_address = models.ForeignKey(Address, on_delete=models.PROTECT, related_name='shipments')
    description = models.CharField(max_length=255)
    cod_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    weight = models.DecimalField(max_digits=8, decimal_places=2, null=True, blank=True)
    status = models.CharField(max_length=30, choices=Status.choices, default=Status.CREATED)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def save(self, *args, **kwargs):
        if not self.tracking_number:
            date = timezone.now().strftime('%Y%m%d')
            last = Shipment.objects.order_by('-id').values_list('id', flat=True).first() or 0
            self.tracking_number = f'DT-{date}-{last + 1:06d}'
        super().save(*args, **kwargs)

    def __str__(self):
        return self.tracking_number


class ShipmentStatus(models.Model):
    shipment = models.ForeignKey(Shipment, on_delete=models.CASCADE, related_name='history')
    status = models.CharField(max_length=30, choices=Shipment.Status.choices)
    note = models.CharField(max_length=255, blank=True)
    location = models.CharField(max_length=150, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ('-created_at',)


class Tour(models.Model):
    name = models.CharField(max_length=150)
    driver = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name='tours')
    date = models.DateField()
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f'{self.name} - {self.date}'


class TourStop(models.Model):
    tour = models.ForeignKey(Tour, on_delete=models.CASCADE, related_name='stops')
    shipment = models.ForeignKey(Shipment, on_delete=models.CASCADE, related_name='tour_stops')
    position = models.PositiveIntegerField(default=1)
    completed = models.BooleanField(default=False)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ('position',)
        unique_together = ('tour', 'shipment')