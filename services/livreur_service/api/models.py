from django.db import models
from django.db.models import F


class Stock(models.Model):
    """A user's stock; distributor products are visible to shops (RG15)."""
    owner_id = models.IntegerField()
    owner_role = models.CharField(max_length=10, default="client")
    produit = models.CharField(max_length=100)
    description = models.CharField(max_length=200, blank=True)
    unite = models.CharField(max_length=20, blank=True)  # carton, sac, caisse...
    quantite = models.PositiveIntegerField(default=0)   # RG16: never below zero
    seuil_min = models.PositiveIntegerField(default=0)

    class Meta:
        constraints = [models.UniqueConstraint(fields=["owner_id", "produit"], name="produit_unique_par_proprietaire")]

    @property
    def faible(self):
        return self.quantite <= self.seuil_min


class StockMouvement(models.Model):
    """RG17: every change of quantity is recorded."""
    stock = models.ForeignKey(Stock, on_delete=models.CASCADE, related_name="mouvements")
    delta = models.IntegerField()
    quantite_apres = models.PositiveIntegerField()
    raison = models.CharField(max_length=100, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
