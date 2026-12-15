from rest_framework import generics
from rest_framework.permissions import AllowAny
from rest_framework_simplejwt.exceptions import InvalidToken
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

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


class Refresh(TokenRefreshView):
    """Renew the access token.

    A deleted account (FC4) keeps refresh tokens that still check out
    cryptographically: SimpleJWT then raises User.DoesNotExist and the client
    gets a 500, so it cannot tell a dead session from a broken server. Answer
    401 instead, which is what makes the app clear its session and ask for a
    new sign-in.
    """

    def post(self, request, *args, **kwargs):
        try:
            return super().post(request, *args, **kwargs)
        except User.DoesNotExist:
            raise InvalidToken("Ce compte n'existe plus. Reconnectez-vous.")


class Me(generics.RetrieveUpdateDestroyAPIView):
    """GET / PATCH the profile, DELETE the account (FC4: deletion on request)."""
    serializer_class = ProfilSerializer

    def get_object(self):
        return self.request.user
