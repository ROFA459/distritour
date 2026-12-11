from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    ROLES = [("client", "Client"), ("livreur", "Livreur")]
    role = models.CharField(max_length=10, choices=ROLES, default="client")
    telephone = models.CharField(max_length=20, blank=True)
    langue = models.CharField(max_length=2, choices=[("fr", "Français"), ("ar", "العربية")], default="fr")
    lat = models.FloatField(null=True, blank=True)
    lng = models.FloatField(null=True, blank=True)
    # client (commerçant)
    nom_commerce = models.CharField(max_length=100, blank=True)
    adresse = models.CharField(max_length=200, blank=True)
    horaires = models.CharField(max_length=100, blank=True)
    # livreur (distributeur)
    vehicule = models.CharField(max_length=60, blank=True)
    capacite = models.PositiveIntegerField(null=True, blank=True)
    rayon_km = models.PositiveIntegerField(default=10)
