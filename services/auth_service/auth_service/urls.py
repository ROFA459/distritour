from django.http import HttpResponse
from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from api.views import Livreurs, Login, Me, Register

urlpatterns = [
    path("api/auth/register/", Register.as_view()),
    path("api/auth/login/", Login.as_view()),
    path("api/auth/refresh/", TokenRefreshView.as_view()),
    path("api/auth/me/", Me.as_view()),
    path("api/auth/livreurs/", Livreurs.as_view()),
    path("health/", lambda request: HttpResponse("ok")),  # checked by Consul
]
