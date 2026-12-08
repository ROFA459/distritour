from django.contrib import admin

from .models import Address, Shipment, ShipmentStatus, Store, Tour, TourStop

admin.site.register(Address)
admin.site.register(Store)
admin.site.register(Shipment)
admin.site.register(ShipmentStatus)
admin.site.register(Tour)
admin.site.register(TourStop)
