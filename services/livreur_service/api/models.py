from django.db import models


class Stock(models.Model):
    livreur_id = models.IntegerField()
    produit = models.CharField(max_length=100)
    quantite = models.PositiveIntegerField(default=0)
