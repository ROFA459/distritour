from rest_framework import generics
from rest_framework.permissions import AllowAny
from rest_framework_simplejwt.views import TokenObtainPairView

from .models import User
from .serializers import (
    LivreurPublicSerializer,
    LoginSerializer,
    ProfilSerializer,
    RegisterSerializer,
)


class Register(generics.CreateAPIView):
    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]
    authentication_classes = []


class Login(TokenObtainPairView):
    serializer_class = LoginSerializer


class Livreurs(generics.ListAPIView):
    """Distributors a shop can order from. `ids=1,2` limits the list (used by livreur_service)."""
    serializer_class = LivreurPublicSerializer

    def get_queryset(self):
        qs = User.objects.filter(role="livreur", is_active=True).order_by("id")
        ids = self.request.query_params.get("ids")
        if ids:
            voulus = [int(i) for i in ids.split(",") if i.strip().isdigit()]
            qs = qs.filter(id__in=voulus)
        return qs


class Me(generics.RetrieveUpdateDestroyAPIView):
    """GET / PATCH the profile, DELETE the account (FC4: deletion on request)."""
    serializer_class = ProfilSerializer

    def get_object(self):
        return self.request.user
