from django.http import HttpResponse
from django.urls import path
from rest_framework.routers import DefaultRouter

from api.views import StockViewSet, tournee

router = DefaultRouter()
router.register("api/stock", StockViewSet, basename="stock")
urlpatterns = [path("api/tournee/", tournee)] + router.urls

urlpatterns += [path("health/", lambda request: HttpResponse("ok"))]  # checked by Consul
