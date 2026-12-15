from datetime import timedelta
from types import SimpleNamespace
from unittest.mock import patch

from django.test import RequestFactory, TestCase
from django.utils import timezone
from rest_framework_simplejwt.tokens import AccessToken

from .models import Demande, DemandeLigne, Evaluation
from .serializers import DemandeSerializer
from .services import StockInsuffisant


class DemandePrivacyTests(TestCase):
    def setUp(self):
        self.demande = Demande.objects.create(
            client_id=10,
            urgence="aucune",
            lat=36.75,
            lng=3.05,
            expire_at=timezone.now() + timedelta(hours=24),
            commerce_nom="Épicerie Test",
            commerce_adresse="Rue Test",
            commerce_tel="0555000001",
        )
        DemandeLigne.objects.create(
            demande=self.demande,
            produit="Eau",
            quantite=2,
            unite="caisse",
        )
        self.factory = RequestFactory()

    def serialize_as(self, role, user_id):
        request = self.factory.get("/")
        request.user = SimpleNamespace(id=user_id)
        request.auth = {"role": role}
        return DemandeSerializer(
            self.demande,
            context={"request": request},
        ).data

    def test_shop_phone_is_hidden_from_distributors_until_acceptance(self):
        open_request = self.serialize_as("livreur", 20)
        self.assertNotIn("commerce_tel", open_request)

        self.demande.statut = "acceptee"
        self.demande.livreur_id = 20
        self.demande.save(update_fields=["statut", "livreur_id"])
        accepted_by_me = self.serialize_as("livreur", 20)
        accepted_by_other = self.serialize_as("livreur", 21)

        self.assertEqual(accepted_by_me["commerce_tel"], "0555000001")
        self.assertNotIn("commerce_tel", accepted_by_other)
        self.assertNotIn("livreur_tel", accepted_by_me)

    def test_shop_only_sees_assigned_distributor_contact_and_rating_state(self):
        self.demande.livreur_id = 20
        self.demande.livreur_nom = "Livreur Test"
        self.demande.livreur_tel = "0555000002"
        self.demande.statut = "livree"
        self.demande.save()

        before_rating = self.serialize_as("client", 10)
        self.assertEqual(before_rating["livreur_tel"], "0555000002")
        self.assertFalse(before_rating["evaluee"])

        Evaluation.objects.create(
            demande=self.demande,
            auteur_id=10,
            cible_id=20,
            note=5,
        )
        after_rating = self.serialize_as("client", 10)
        self.assertTrue(after_rating["evaluee"])


class CommandeCatalogueTests(TestCase):
    """A request built from a catalogue: addressed, and backed by held stock."""

    COMMERCE, LIVREUR, AUTRE = 10, 20, 21

    def setUp(self):
        self.profil = {
            "id": self.LIVREUR, "username": "livreur1", "first_name": "",
            "last_name": "", "telephone": "0555000002", "vehicule": "Camion",
            "nom_commerce": "", "adresse": "", "lat": 36.78, "lng": 3.06,
        }

    def entetes(self, user_id, role):
        jeton = AccessToken()
        jeton["user_id"] = str(user_id)   # SimpleJWT stores the id as a string
        jeton["role"] = role
        return {"HTTP_AUTHORIZATION": f"Bearer {jeton}"}

    def creer_demande(self, distributeur_id=None, produit_id=5, quantite=4):
        demande = Demande.objects.create(
            client_id=self.COMMERCE,
            distributeur_id=distributeur_id,
            lat=36.76, lng=3.05,
            expire_at=timezone.now() + timedelta(hours=24),
            commerce_nom="Epicerie Test",
        )
        DemandeLigne.objects.create(
            demande=demande, produit="Lait UHT", produit_id=produit_id,
            quantite=quantite, unite="carton",
        )
        return demande

    def accepter(self, demande, user_id=None, reservation=None):
        """POST /accepter/ with the two cross-service calls stubbed."""
        with patch("api.views.profil_auth", return_value=self.profil), patch(
            "api.views.reserver_stock",
            side_effect=reservation,
            return_value=None,
        ) as reserver:
            reponse = self.client.post(
                f"/api/demandes/{demande.id}/accepter/",
                **self.entetes(user_id or self.LIVREUR, "livreur"),
            )
        return reponse, reserver

    # ---------- addressing (RG5) ----------
    def test_a_distributor_cannot_take_a_request_addressed_to_someone_else(self):
        demande = self.creer_demande(distributeur_id=self.LIVREUR)
        reponse, reserver = self.accepter(demande, user_id=self.AUTRE)

        self.assertEqual(reponse.status_code, 403)
        reserver.assert_not_called()
        demande.refresh_from_db()
        self.assertEqual(demande.statut, "en_attente")

    def test_an_addressed_request_is_hidden_from_the_other_distributors(self):
        mienne = self.creer_demande(distributeur_id=self.LIVREUR)
        autre = self.creer_demande(distributeur_id=self.AUTRE)
        ouverte = self.creer_demande(distributeur_id=None)

        reponse = self.client.get(
            "/api/demandes/?lat=36.76&lng=3.05&rayon=10",
            **self.entetes(self.LIVREUR, "livreur"),
        )
        self.assertEqual(reponse.status_code, 200)
        vues = {d["id"] for d in reponse.json()}
        self.assertEqual(vues, {mienne.id, ouverte.id})
        self.assertNotIn(autre.id, vues)

    def test_an_addressed_request_ignores_the_search_radius(self):
        loin = self.creer_demande(distributeur_id=self.LIVREUR)
        Demande.objects.filter(pk=loin.pk).update(lat=20.0, lng=1.0)  # ~2000 km away

        reponse = self.client.get(
            "/api/demandes/?lat=36.76&lng=3.05&rayon=1",
            **self.entetes(self.LIVREUR, "livreur"),
        )
        self.assertIn(loin.id, {d["id"] for d in reponse.json()})

    # ---------- holding the stock (RG18) ----------
    def test_accepting_holds_the_quantities_on_the_distributor_stock(self):
        demande = self.creer_demande(distributeur_id=self.LIVREUR)
        reponse, reserver = self.accepter(demande)

        self.assertEqual(reponse.status_code, 200)
        reserver.assert_called_once()
        self.assertEqual(reserver.call_args.args[2], self.LIVREUR)
        demande.refresh_from_db()
        self.assertEqual(demande.statut, "acceptee")
        self.assertEqual(demande.livreur_id, self.LIVREUR)
        self.assertEqual(
            demande.livreur_nom, "livreur1", "falls back to the account name"
        )

    def test_a_failed_hold_rolls_the_acceptance_back(self):
        demande = self.creer_demande(distributeur_id=self.LIVREUR)
        reponse, _ = self.accepter(
            demande,
            reservation=StockInsuffisant(detail="Stock insuffisant pour Lait UHT"),
        )

        self.assertEqual(reponse.status_code, 409)
        self.assertIn("Lait UHT", reponse.json()["detail"])
        demande.refresh_from_db()
        self.assertEqual(demande.statut, "en_attente", "the shop keeps an open request")
        self.assertIsNone(demande.livreur_id)
        self.assertEqual(demande.livreur_nom, "")

    def test_releasing_gives_the_quantities_back(self):
        demande = self.creer_demande(distributeur_id=self.LIVREUR)
        self.accepter(demande)

        with patch("api.views.liberer_stock") as liberer:
            reponse = self.client.post(
                f"/api/demandes/{demande.id}/liberer/",
                **self.entetes(self.LIVREUR, "livreur"),
            )
        self.assertEqual(reponse.status_code, 200)
        liberer.assert_called_once()
        self.assertEqual(liberer.call_args.args[2], self.LIVREUR)
        demande.refresh_from_db()
        self.assertEqual(demande.statut, "en_attente")
        self.assertEqual(demande.livreur_tel, "")

    def test_a_cancellation_by_the_shop_gives_the_quantities_back(self):
        demande = self.creer_demande(distributeur_id=self.LIVREUR)
        self.accepter(demande)

        with patch("api.views.liberer_stock") as liberer:
            reponse = self.client.post(
                f"/api/demandes/{demande.id}/annuler/",
                {"motif": "plus besoin"},
                content_type="application/json",
                **self.entetes(self.COMMERCE, "client"),
            )
        self.assertEqual(reponse.status_code, 200)
        liberer.assert_called_once()
        self.assertEqual(liberer.call_args.args[2], self.LIVREUR)
        demande.refresh_from_db()
        self.assertEqual(demande.statut, "annulee")

    # ---------- validation ----------
    def test_a_catalogue_line_requires_its_distributor(self):
        with patch("api.views.profil_auth", return_value=self.profil):
            reponse = self.client.post(
                "/api/demandes/",
                {
                    "lignes": [{"produit": "Lait", "produit_id": 5, "quantite": 2}],
                    "lat": 36.76,
                    "lng": 3.05,
                },
                content_type="application/json",
                **self.entetes(self.COMMERCE, "client"),
            )
        self.assertEqual(reponse.status_code, 400)
        self.assertIn("distributeur_id", reponse.json())
