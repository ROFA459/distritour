"""Stock, catalogue and reservations (RG15 to RG18)."""
from unittest.mock import patch

from django.test import TestCase
from rest_framework_simplejwt.tokens import AccessToken

from .models import Stock, StockMouvement
from .views import SERVICE_TOKEN

COMMERCE, LIVREUR, AUTRE = 10, 20, 21


def entetes(user_id, role):
    """A stateless token like auth_service issues: these services hold no users."""
    jeton = AccessToken()
    jeton["user_id"] = str(user_id)   # SimpleJWT stores the id as a string
    jeton["role"] = role
    return {"HTTP_AUTHORIZATION": f"Bearer {jeton}"}


class CatalogueTests(TestCase):
    def setUp(self):
        self.lait = Stock.objects.create(owner_id=LIVREUR, produit="Lait UHT", quantite=40,
                                         seuil_min=5, unite="carton")
        self.rupture = Stock.objects.create(owner_id=LIVREUR, produit="Café", quantite=0)
        self.mien = Stock.objects.create(owner_id=COMMERCE, produit="Lait UHT", quantite=3)
        self.fiches = {LIVREUR: {"id": LIVREUR, "nom": "Ali", "telephone": "0555",
                                 "vehicule": "Camion", "lat": 36.78, "lng": 3.06}}

    def lire(self, requete="", user_id=COMMERCE, role="client"):
        with patch("api.views.fiches_livreurs", return_value=self.fiches):
            return self.client.get(f"/api/catalogue/{requete}", **entetes(user_id, role))

    def test_only_the_distributors_products_in_stock_are_listed(self):
        reponse = self.lire()
        self.assertEqual(reponse.status_code, 200)
        identifiants = [p["id"] for p in reponse.json()]
        self.assertEqual(identifiants, [self.lait.id])  # not the shop's own, not the empty one

    def test_the_card_of_the_distributor_is_joined_and_the_threshold_stays_private(self):
        produit = self.lire().json()[0]
        self.assertEqual(produit["distributeur_id"], LIVREUR)
        self.assertEqual(produit["distributeur_nom"], "Ali")
        self.assertEqual(produit["unite"], "carton")
        self.assertNotIn("seuil_min", produit)

    def test_out_of_stock_products_can_be_asked_for(self):
        identifiants = [p["id"] for p in self.lire("?disponible=0").json()]
        self.assertCountEqual(identifiants, [self.lait.id, self.rupture.id])

    def test_search_and_distance(self):
        self.assertEqual(self.lire("?q=lait").json()[0]["id"], self.lait.id)
        self.assertEqual(self.lire("?q=inconnu").json(), [])
        proche = self.lire("?lat=36.76&lng=3.05").json()[0]
        self.assertAlmostEqual(proche["distance_km"], 2.35, places=1)

    def test_the_catalogue_answers_502_when_the_accounts_service_is_down(self):
        with patch("api.views.fiches_livreurs", return_value={}):
            reponse = self.client.get("/api/catalogue/", **entetes(COMMERCE, "client"))
        self.assertEqual(reponse.status_code, 502)


class ReservationTests(TestCase):
    def setUp(self):
        self.lait = Stock.objects.create(owner_id=LIVREUR, produit="Lait UHT", quantite=40)
        self.huile = Stock.objects.create(owner_id=LIVREUR, produit="Huile", quantite=5)

    def mouvement(self, chemin, lignes, user_id=LIVREUR, role="livreur", **extra):
        corps = {"demande_id": 7, "lignes": lignes, **extra}
        return self.client.post(f"/api/stock/{chemin}/", corps,
                                content_type="application/json", **entetes(user_id, role))

    def test_accepting_holds_the_quantity_and_journals_it(self):
        reponse = self.mouvement("reserver", [{"produit_id": self.lait.id, "quantite": 10}])
        self.assertEqual(reponse.status_code, 200)
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 30)
        mouvement = StockMouvement.objects.get(stock=self.lait)
        self.assertEqual(mouvement.delta, -10)
        self.assertEqual(mouvement.quantite_apres, 30)
        self.assertIn("réservation demande #7", mouvement.raison)

    def test_a_reservation_is_all_lines_or_none(self):
        reponse = self.mouvement("reserver", [
            {"produit_id": self.lait.id, "quantite": 10},
            {"produit_id": self.huile.id, "quantite": 99},   # more than the 5 in stock
        ])
        self.assertEqual(reponse.status_code, 409)
        self.assertIn("Huile", reponse.json()["detail"])
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 40, "the first line was rolled back")
        self.assertFalse(StockMouvement.objects.exists())

    def test_releasing_gives_the_quantity_back(self):
        self.mouvement("reserver", [{"produit_id": self.lait.id, "quantite": 6}])
        self.mouvement("liberer", [{"produit_id": self.lait.id, "quantite": 6}])
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 40)
        self.assertEqual([m.delta for m in self.lait.mouvements.order_by("id")], [-6, 6])

    def test_free_text_lines_move_nothing(self):
        reponse = self.mouvement("reserver", [{"produit": "Pain", "quantite": 3}])
        self.assertEqual(reponse.status_code, 200)
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 40)

    def test_a_distributor_cannot_reserve_on_someone_elses_stock(self):
        reponse = self.mouvement("reserver", [{"produit_id": self.lait.id, "quantite": 1}],
                                 user_id=AUTRE)
        self.assertEqual(reponse.status_code, 409)
        self.assertIn("ne fait pas partie de votre stock", reponse.json()["detail"])
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 40)

    def test_a_shop_token_alone_cannot_move_a_stock(self):
        reponse = self.mouvement("reserver", [{"produit_id": self.lait.id, "quantite": 1}],
                                 user_id=COMMERCE, role="client")
        self.assertEqual(reponse.status_code, 403)

    def test_client_service_releases_for_the_distributor_with_the_service_token(self):
        """A shop cancelling its request has to give the held quantities back."""
        self.mouvement("reserver", [{"produit_id": self.lait.id, "quantite": 8}])
        reponse = self.client.post(
            "/api/stock/liberer/",
            {"demande_id": 7, "owner_id": LIVREUR, "lignes": [{"produit_id": self.lait.id, "quantite": 8}]},
            content_type="application/json",
            HTTP_X_SERVICE_TOKEN=SERVICE_TOKEN,
            **entetes(COMMERCE, "client"),
        )
        self.assertEqual(reponse.status_code, 200)
        self.lait.refresh_from_db()
        self.assertEqual(self.lait.quantite, 40)

    def test_a_wrong_service_token_is_refused(self):
        reponse = self.client.post(
            "/api/stock/liberer/",
            {"demande_id": 7, "owner_id": LIVREUR, "lignes": [{"produit_id": self.lait.id, "quantite": 8}]},
            content_type="application/json",
            HTTP_X_SERVICE_TOKEN="faux",
            **entetes(COMMERCE, "client"),
        )
        self.assertEqual(reponse.status_code, 403)
