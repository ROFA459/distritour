from rest_framework import generics
from rest_framework.permissions import AllowAny
from rest_framework_simplejwt.views import TokenObtainPairView

from .serializers import LoginSerializer, ProfilSerializer, RegisterSerializer


class Register(generics.CreateAPIView):
    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]
    authentication_classes = []


class Login(TokenObtainPairView):
    serializer_class = LoginSerializer


class Me(generics.RetrieveUpdateDestroyAPIView):
    """GET / PATCH the profile, DELETE the account (FC4: deletion on request)."""
    serializer_class = ProfilSerializer

    def get_object(self):
        return self.request.user
