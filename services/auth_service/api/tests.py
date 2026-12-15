"""Accounts and the public list of distributors the catalogue is built on."""
from django.test import TestCase

from .models import User

PASSWORD = "Distri!2026pass"


class LivreursPubliesTests(TestCase):
    def setUp(self):
        self.livreur = User.objects.create_user(
            username="livreur1", password=PASSWORD, role="livreur",
            first_name="Ali", last_name="B.", telephone="0555000002",
            vehicule="Camion", capacite=500, rayon_km=20, lat=36.78, lng=3.06,
        )
        self.sans_nom = User.objects.create_user(
            username="livreur2", password=PASSWORD, role="livreur",
        )
        self.commerce = User.objects.create_user(
            username="commerce1", password=PASSWORD, role="client",
            nom_commerce="Épicerie Test",
        )

    def entetes(self, username):
        reponse = self.client.post(
            "/api/auth/login/",
            {"username": username, "password": PASSWORD},
            content_type="application/json",
        )
        self.assertEqual(reponse.status_code, 200, reponse.content)
        return {"HTTP_AUTHORIZATION": f"Bearer {reponse.json()['access']}"}

    def lire(self, requete="", username="commerce1"):
        return self.client.get(f"/api/auth/livreurs/{requete}", **self.entetes(username))

    def test_a_shop_reads_the_distributors_only(self):
        reponse = self.lire()
        self.assertEqual(reponse.status_code, 200)
        noms = {fiche["id"]: fiche for fiche in reponse.json()}
        self.assertCountEqual(noms, [self.livreur.id, self.sans_nom.id])
        self.assertNotIn(self.commerce.id, noms)

    def test_the_card_names_the_distributor_and_hides_the_credentials(self):
        fiche = next(f for f in self.lire().json() if f["id"] == self.livreur.id)
        self.assertEqual(fiche["nom"], "Ali B.")
        self.assertEqual(fiche["telephone"], "0555000002")
        self.assertEqual(fiche["vehicule"], "Camion")
        self.assertEqual(fiche["lat"], 36.78)
        for champ in ("password", "email", "username", "is_staff"):
            self.assertNotIn(champ, fiche)

    def test_the_account_name_is_used_when_no_name_was_given(self):
        fiche = next(f for f in self.lire().json() if f["id"] == self.sans_nom.id)
        self.assertEqual(fiche["nom"], "livreur2")

    def test_the_list_can_be_limited_to_some_ids(self):
        fiches = self.lire(f"?ids={self.livreur.id}").json()
        self.assertEqual([f["id"] for f in fiches], [self.livreur.id])

    def test_a_deactivated_distributor_disappears(self):
        User.objects.filter(pk=self.sans_nom.pk).update(is_active=False)
        self.assertEqual([f["id"] for f in self.lire().json()], [self.livreur.id])

    def test_the_list_needs_a_token(self):
        self.assertEqual(self.client.get("/api/auth/livreurs/").status_code, 401)


class InscriptionTests(TestCase):
    def inscrire(self, **champs):
        return self.client.post(
            "/api/auth/register/",
            {"password": PASSWORD, **champs},
            content_type="application/json",
        )

    def test_a_distributor_signs_up_with_its_vehicle_and_radius(self):
        reponse = self.inscrire(
            username="livreur9", role="livreur", vehicule="Fourgon", rayon_km=15,
        )
        self.assertEqual(reponse.status_code, 201, reponse.content)
        livreur = User.objects.get(username="livreur9")
        self.assertEqual(livreur.role, "livreur")
        self.assertEqual(livreur.rayon_km, 15)
        self.assertNotEqual(livreur.password, PASSWORD, "the password is hashed")

    def test_the_radius_stays_between_1_and_50_km(self):
        self.assertEqual(
            self.inscrire(username="livreur8", role="livreur", rayon_km=99).status_code,
            400,
        )

    def test_an_unknown_role_is_refused(self):
        self.assertEqual(
            self.inscrire(username="x1", role="admin").status_code, 400
        )

    def test_the_login_carries_the_role_and_the_profile(self):
        self.inscrire(username="commerce9", role="client", nom_commerce="Chez Nous")
        reponse = self.client.post(
            "/api/auth/login/",
            {"username": "commerce9", "password": PASSWORD},
            content_type="application/json",
        )
        data = reponse.json()
        self.assertEqual(data["role"], "client")
        self.assertEqual(data["nom_commerce"], "Chez Nous")
        self.assertIn("access", data)
        self.assertIn("refresh", data)


class RenouvellementTests(TestCase):
    """FC4: deleting an account must not turn later refreshes into 500s."""

    def setUp(self):
        self.compte = User.objects.create_user(
            username="jetable", password=PASSWORD, role="client",
        )

    def jetons(self):
        reponse = self.client.post(
            "/api/auth/login/",
            {"username": "jetable", "password": PASSWORD},
            content_type="application/json",
        )
        self.assertEqual(reponse.status_code, 200, reponse.content)
        return reponse.json()

    def rafraichir(self, refresh):
        return self.client.post(
            "/api/auth/refresh/",
            {"refresh": refresh},
            content_type="application/json",
        )

    def test_a_valid_refresh_returns_a_new_access_token(self):
        reponse = self.rafraichir(self.jetons()["refresh"])

        self.assertEqual(reponse.status_code, 200)
        self.assertIn("access", reponse.json())

    def test_a_refresh_for_a_deleted_account_answers_401_not_500(self):
        refresh = self.jetons()["refresh"]
        self.compte.delete()

        reponse = self.rafraichir(refresh)

        self.assertEqual(reponse.status_code, 401, reponse.content)
        self.assertEqual(reponse.json()["code"], "token_not_valid")

    def test_a_broken_refresh_token_is_refused(self):
        self.assertEqual(self.rafraichir("n-importe-quoi").status_code, 401)

    def test_a_missing_refresh_token_is_a_bad_request(self):
        reponse = self.client.post(
            "/api/auth/refresh/", {}, content_type="application/json",
        )
        self.assertEqual(reponse.status_code, 400)
