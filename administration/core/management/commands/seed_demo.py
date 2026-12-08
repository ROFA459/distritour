from django.core.management.base import BaseCommand

from core.models import Produit, User


class Command(BaseCommand):
    help = 'Crée les utilisateurs et produits de démonstration.'

    def handle(self, *args, **options):
        users = (
            ('admin', 'admin', '12 Rue Centrale, Alger', 36.7538, 3.0588),
            ('client1', 'client', '45 Rue Didouche Mourad, Alger', 36.7653, 3.0472),
            ('livreur1', 'livreur', '8 Avenue Hassen Badi, Alger', 36.7281, 3.0715),
        )
        for username, role, adresse, lat, lng in users:
            user, created = User.objects.get_or_create(username=username, defaults={
                'role': role,
                'adresse': adresse,
                'lat': lat,
                'lng': lng,
                'is_staff': role == 'admin',
                'is_superuser': role == 'admin',
            })
            if created:
                user.set_password('demo1234')
                user.save()

        products = (
            ('Casque Bluetooth', 4500, True),
            ('Chargeur USB-C', 900, True),
            ('Support téléphone', 1200, True),
            ('Câble HDMI', 800, False),
        )
        for nom, prix, disponible in products:
            Produit.objects.get_or_create(nom=nom, defaults={'prix': prix, 'disponible': disponible})

        self.stdout.write(self.style.SUCCESS('Données de démonstration créées.'))

