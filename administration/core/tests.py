from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import AccessToken

from .models import Produit


class AdministrationApiTests(TestCase):
    def setUp(self):
        self.api = APIClient()
        self.user = get_user_model().objects.create_user(
            username='client_test', password='demo1234', role='client',
            adresse='Alger Centre', lat=36.7538, lng=3.0588,
        )
        Produit.objects.create(nom='Produit test', prix='1500.00', disponible=True)

    def test_login_returns_user_and_role_claims(self):
        response = self.api.post('/api/login/', {
            'username': 'client_test', 'password': 'demo1234',
        }, format='json')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data['role'], 'client')
        token = AccessToken(response.data['access'])
        self.assertEqual(token['user_id'], self.user.id)
        self.assertEqual(token['role'], 'client')
        self.assertEqual(token['adresse'], 'Alger Centre')
        self.assertEqual(token['lat'], '36.753800')
        self.assertEqual(token['lng'], '3.058800')

    def test_login_rejects_invalid_credentials(self):
        response = self.api.post('/api/login/', {
            'username': 'client_test', 'password': 'incorrect',
        }, format='json')
        self.assertEqual(response.status_code, 400)

    def test_produit_list_requires_authentication(self):
        response = self.api.get('/api/produits/')
        self.assertEqual(response.status_code, 401)

    def test_produit_list_returns_only_available_products(self):
        Produit.objects.create(nom='Indisponible', prix='200.00', disponible=False)
        login = self.api.post('/api/login/', {
            'username': 'client_test', 'password': 'demo1234',
        }, format='json')
        self.api.credentials(HTTP_AUTHORIZATION='Bearer ' + login.data['access'])
        response = self.api.get('/api/produits/')
        self.assertEqual(response.status_code, 200)
        self.assertEqual([item['nom'] for item in response.data], ['Produit test'])

    def test_produit_detail_with_token(self):
        produit = Produit.objects.get(nom='Produit test')
        login = self.api.post('/api/login/', {
            'username': 'client_test', 'password': 'demo1234',
        }, format='json')
        self.api.credentials(HTTP_AUTHORIZATION='Bearer ' + login.data['access'])
        response = self.api.get(f'/api/produits/{produit.id}/')
        self.assertEqual(response.status_code, 200)