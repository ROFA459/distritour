from django.http import HttpResponse
from django.urls import path
from api.views import Livreurs, Login, Me, Refresh, Register

urlpatterns = [
    path("api/auth/register/", Register.as_view()),
    path("api/auth/login/", Login.as_view()),
    path("api/auth/refresh/", Refresh.as_view()),
    path("api/auth/me/", Me.as_view()),
    path("api/auth/livreurs/", Livreurs.as_view()),
    path("health/", lambda request: HttpResponse("ok")),  # checked by Consul
]
