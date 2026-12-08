from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    ROLES = [("client", "Client"), ("livreur", "Livreur")]
    role = models.CharField(max_length=10, choices=ROLES)
    telephone = models.CharField(max_length=20, blank=True)
    lat = models.FloatField(null=True, blank=True)
    lng = models.FloatField(null=True, blank=True)
