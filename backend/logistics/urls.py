from rest_framework.routers import DefaultRouter

from .views import AddressViewSet, ShipmentViewSet, StoreViewSet, TourStopViewSet, TourViewSet

router = DefaultRouter()
router.register('addresses', AddressViewSet, basename='address')
router.register('stores', StoreViewSet, basename='store')
router.register('shipments', ShipmentViewSet, basename='shipment')
router.register('tours', TourViewSet, basename='tour')
router.register('tour-stops', TourStopViewSet, basename='tour-stop')

urlpatterns = router.urls

