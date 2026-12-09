from django.contrib.auth import authenticate
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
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


class RegisterSerializer(serializers.Serializer):
    username = serializers.CharField(max_length=150)
    email = serializers.EmailField(max_length=254)
    password = serializers.CharField(write_only=True, trim_whitespace=False)
    first_name = serializers.CharField(max_length=150, required=False, allow_blank=True)
    last_name = serializers.CharField(max_length=150, required=False, allow_blank=True)
    role = serializers.ChoiceField(choices=('client', 'livreur'))

    def validate_username(self, value):
        value = value.strip()
        if User.objects.filter(username__iexact=value).exists():
            raise serializers.ValidationError('Ce nom d’utilisateur est déjà utilisé.')
        return value

    def validate_email(self, value):
        value = value.strip().lower()
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError('Cette adresse e-mail est déjà utilisée.')
        return value

    def validate(self, attrs):
        user = User(
            username=attrs['username'],
            email=attrs['email'],
            first_name=attrs.get('first_name', ''),
            last_name=attrs.get('last_name', ''),
        )
        try:
            validate_password(attrs['password'], user=user)
        except DjangoValidationError as error:
            raise serializers.ValidationError({'password': error.messages}) from error
        return attrs

    def create(self, validated_data):
        return User.objects.create_user(**validated_data)

    def to_representation(self, instance):
        return {
            'user_id': instance.pk,
            'username': instance.username,
            'email': instance.email,
            'first_name': instance.first_name,
            'last_name': instance.last_name,
            'role': instance.role,
        }
