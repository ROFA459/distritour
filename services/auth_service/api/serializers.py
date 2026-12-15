from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from .models import User

PROFIL = ["id", "username", "email", "first_name", "last_name", "role", "telephone", "langue", "lat", "lng",
          "nom_commerce", "adresse", "horaires", "vehicule", "capacite", "rayon_km"]


def verifier_position(data):
    lat, lng = data.get("lat"), data.get("lng")
    if lat is not None and not -90 <= lat <= 90:
        raise serializers.ValidationError({"lat": "Latitude invalide"})
    if lng is not None and not -180 <= lng <= 180:
        raise serializers.ValidationError({"lng": "Longitude invalide"})
    rayon = data.get("rayon_km")
    if rayon is not None and not 1 <= rayon <= 50:
        raise serializers.ValidationError({"rayon_km": "Entre 1 et 50 km"})
    return data


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, validators=[validate_password])

    class Meta:
        model = User
        fields = PROFIL + ["password"]

    def validate(self, data):
        return verifier_position(data)

    def create(self, data):
        return User.objects.create_user(**data)  # hashes the password


class ProfilSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = PROFIL
        read_only_fields = ["username", "role"]

    def validate(self, data):
        return verifier_position(data)


class LivreurPublicSerializer(serializers.ModelSerializer):
    """Public card of a distributor: what a shop may see before ordering."""
    nom = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ["id", "nom", "telephone", "vehicule", "capacite", "rayon_km", "lat", "lng"]

    def get_nom(self, user):
        complet = f"{user.first_name} {user.last_name}".strip()
        return complet or user.username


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
