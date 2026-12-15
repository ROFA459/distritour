from types import SimpleNamespace

from rest_framework.test import APITestCase

from .models import Stock


class SharedDistributorStockTests(APITestCase):
    def test_legacy_distributor_stock_is_classified_for_client_visibility(self):
        legacy_stock = Stock.objects.create(
            owner_id=20,
            produit="Semoule",
            quantite=6,
        )
        self.client.force_authenticate(
            user=SimpleNamespace(id=20, is_authenticated=True),
            token={"role": "livreur"},
        )

        self.assertEqual(self.client.get("/api/stock/").status_code, 200)
        legacy_stock.refresh_from_db()
        self.assertEqual(legacy_stock.owner_role, "livreur")

        self.client.force_authenticate(
            user=SimpleNamespace(id=10, is_authenticated=True),
            token={"role": "client"},
        )
        visible = self.client.get("/api/stock/")
        self.assertEqual(
            [item["produit"] for item in visible.data],
            ["Semoule"],
        )

    def test_client_can_see_distributor_stock_but_cannot_edit_it(self):
        distributor_stock = Stock.objects.create(
            owner_id=20,
            owner_role="livreur",
            produit="Farine",
            quantite=12,
        )
        Stock.objects.create(
            owner_id=30,
            owner_role="client",
            produit="Huile privée",
            quantite=4,
        )

        self.client.force_authenticate(
            user=SimpleNamespace(id=10, is_authenticated=True),
            token={"role": "client"},
        )
        response = self.client.get("/api/stock/")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            [item["id"] for item in response.data],
            [distributor_stock.id],
        )
        self.assertEqual(response.data[0]["owner_role"], "livreur")
        self.assertEqual(
            self.client.patch(
                f"/api/stock/{distributor_stock.id}/",
                {"quantite": 0},
            ).status_code,
            404,
        )

    def test_new_distributor_stock_is_visible_to_clients(self):
        self.client.force_authenticate(
            user=SimpleNamespace(id=20, is_authenticated=True),
            token={"role": "livreur"},
        )
        created = self.client.post(
            "/api/stock/",
            {"produit": "Lait", "quantite": 8, "seuil_min": 2},
        )

        self.assertEqual(created.status_code, 201)
        self.assertEqual(created.data["owner_role"], "livreur")

        self.client.force_authenticate(
            user=SimpleNamespace(id=10, is_authenticated=True),
            token={"role": "client"},
        )
        visible = self.client.get("/api/stock/")
        self.assertEqual(visible.status_code, 200)
        self.assertEqual(
            [item["produit"] for item in visible.data],
            ["Lait"],
        )
