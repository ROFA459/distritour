from django.db import models


class Demande(models.Model):
    STATUTS = [("en_attente", "En attente"), ("acceptee", "Acceptée"), ("livree", "Livrée")]
    URGENCES = [("normal", "Normal"), ("urgent", "Urgent")]

    client_id = models.IntegerField()  # users live in auth_service
    livreur_id = models.IntegerField(null=True, blank=True)
    produits = models.TextField()
    urgence = models.CharField(max_length=10, choices=URGENCES, default="normal")
    lat = models.FloatField()          # shop position
    lng = models.FloatField()
    statut = models.CharField(max_length=12, choices=STATUTS, default="en_attente")
    created_at = models.DateTimeField(auto_now_add=True)


class Notification(models.Model):
    user_id = models.IntegerField()
    message = models.CharField(max_length=200)
    created_at = models.DateTimeField(auto_now_add=True)
