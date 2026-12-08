from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from .models import User

PROFIL = ["id", "username", "role", "telephone", "lat", "lng"]


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, validators=[validate_password])

    class Meta:
        model = User
        fields = PROFIL + ["password"]

    def create(self, data):
        return User.objects.create_user(**data)  # hashes the password


class ProfilSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = PROFIL
        read_only_fields = ["username", "role"]


class LoginSerializer(TokenObtainPairSerializer):
    @classmethod
    def get_token(cls, user):
        token = super().get_token(user)
        token["role"] = user.role  # the other services read the role from the token
        return token

    def validate(self, attrs):
        data = super().validate(attrs)
        data.update(ProfilSerializer(self.user).data)
        return data
