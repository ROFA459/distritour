from django.urls import path
from django.http import HttpResponse
from rest_framework.routers import DefaultRouter

from api.views import DemandeViewSet, NotificationViewSet

router = DefaultRouter()
router.register("api/demandes", DemandeViewSet, basename="demandes")
router.register("api/notifications", NotificationViewSet, basename="notifications")
urlpatterns = router.urls

urlpatterns += [path("health/", lambda request: HttpResponse("ok"))]  # checked by Consul
