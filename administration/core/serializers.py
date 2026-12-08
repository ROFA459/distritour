from django.contrib.auth import authenticate
from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken

from .models import Produit, User


class ProduitSerializer(serializers.ModelSerializer):
    class Meta:
        model = Produit
        fields = ('id', 'nom', 'prix', 'disponible')


class LoginSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        user = authenticate(username=attrs['username'], password=attrs['password'])
        if not user:
            raise serializers.ValidationError('Identifiants incorrects.')

        refresh = RefreshToken.for_user(user)
        refresh['role'] = user.role
        refresh['user_id'] = user.id
        refresh['adresse'] = user.adresse
        refresh['lat'] = str(user.lat) if user.lat is not None else None
        refresh['lng'] = str(user.lng) if user.lng is not None else None

        access = refresh.access_token
        access['role'] = user.role
        access['user_id'] = user.id
        access['adresse'] = user.adresse
        access['lat'] = str(user.lat) if user.lat is not None else None
        access['lng'] = str(user.lng) if user.lng is not None else None

        return {
            'access': str(access),
            'refresh': str(refresh),
            'user_id': user.id,
            'role': user.role,
            'adresse': user.adresse,
            'lat': str(user.lat) if user.lat is not None else None,
            'lng': str(user.lng) if user.lng is not None else None,
        }

