from django.core.management.base import BaseCommand

from api.services import expirer


class Command(BaseCommand):
    help = "Expire the open requests that passed their deadline"

    def handle(self, *args, **options):
        print(expirer(), "demande(s) expirée(s)")
