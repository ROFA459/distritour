from django.db import models


class Demande(models.Model):
    STATUTS = [("en_attente", "En attente"), ("acceptee", "Acceptée"), ("en_cours", "En cours de livraison"),
               ("livree", "Livrée"), ("annulee", "Annulée"), ("expiree", "Expirée")]
    URGENCES = [("aujourdhui", "Aujourd'hui"), ("48h", "Sous 48 h"), ("aucune", "Sans urgence")]

    client_id = models.IntegerField()               # users live in auth_service
    livreur_id = models.IntegerField(null=True, blank=True)
    # RG5: a request built from a catalogue is addressed to the distributor who owns it;
    # left empty it stays open to every distributor in the radius.
    distributeur_id = models.IntegerField(null=True, blank=True)
    commerce_nom = models.CharField(max_length=100, blank=True)
    commerce_adresse = models.CharField(max_length=200, blank=True)
    commerce_tel = models.CharField(max_length=20, blank=True)
    livreur_nom = models.CharField(max_length=100, blank=True)
    livreur_tel = models.CharField(max_length=20, blank=True)
    livreur_vehicule = models.CharField(max_length=60, blank=True)
    urgence = models.CharField(max_length=12, choices=URGENCES, default="aucune")
    remarque = models.CharField(max_length=300, blank=True)
    lat = models.FloatField()                       # shop position
    lng = models.FloatField()
    statut = models.CharField(max_length=12, choices=STATUTS, default="en_attente")
    motif_annulation = models.CharField(max_length=300, blank=True)
    expire_at = models.DateTimeField()
    created_at = models.DateTimeField(auto_now_add=True)


class DemandeLigne(models.Model):
    demande = models.ForeignKey(Demande, on_delete=models.CASCADE, related_name="lignes")
    produit = models.CharField(max_length=100)
    produit_id = models.IntegerField(null=True, blank=True)  # Stock id in livreur_service
    quantite = models.PositiveIntegerField()
    unite = models.CharField(max_length=20, blank=True)


class Notification(models.Model):
    user_id = models.IntegerField()
    message = models.CharField(max_length=200)
    lue = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)


class Evaluation(models.Model):
    demande = models.ForeignKey(Demande, on_delete=models.CASCADE, related_name="evaluations")
    auteur_id = models.IntegerField()
    cible_id = models.IntegerField()
    note = models.PositiveSmallIntegerField()
    commentaire = models.CharField(max_length=300, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [models.UniqueConstraint(fields=["demande", "auteur_id"], name="une_note_par_partie")]


class DriverCapacityLock(models.Model):
    livreur_id = models.IntegerField(primary_key=True)
