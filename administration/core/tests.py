from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import AccessToken

from .models import Produit


class AdministrationApiTests(TestCase):
    def setUp(self):
        self.api = APIClient()
        self.user = get_user_model().objects.create_user(
            username='client_test', email='client_test@example.com',
            password='demo1234', role='client',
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

    def test_register_creates_client_and_can_login_with_jwt(self):
        response = self.api.post('/api/register/', {
            'username': 'nouveau@example.com',
            'email': 'Nouveau@Example.com',
            'password': 'UnMotDePasseSolide2026!',
            'first_name': 'Nouveau',
            'last_name': 'Commerçant',
            'role': 'client',
        }, format='json')
        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data['role'], 'client')
        self.assertEqual(response.data['email'], 'nouveau@example.com')

        user = get_user_model().objects.get(username='nouveau@example.com')
        self.assertTrue(user.check_password('UnMotDePasseSolide2026!'))
        self.assertEqual(user.first_name, 'Nouveau')
        self.assertEqual(user.last_name, 'Commerçant')

        login = self.api.post('/api/login/', {
            'username': 'nouveau@example.com',
            'password': 'UnMotDePasseSolide2026!',
        }, format='json')
        self.assertEqual(login.status_code, 200)
        self.assertEqual(login.data['role'], 'client')
        self.assertEqual(AccessToken(login.data['access'])['role'], 'client')

    def test_register_rejects_duplicate_username_and_email(self):
        data = {
            'username': 'client_test',
            'email': 'new@example.com',
            'password': 'UnMotDePasseSolide2026!',
            'role': 'client',
        }
        response = self.api.post('/api/register/', data, format='json')
        self.assertEqual(response.status_code, 400)

        data.update(username='new@example.com', email='CLIENT_TEST@example.com')
        response = self.api.post('/api/register/', data, format='json')
        self.assertEqual(response.status_code, 400)

    def test_register_rejects_admin_role_and_weak_password(self):
        data = {
            'username': 'new@example.com',
            'email': 'new@example.com',
            'password': 'UnMotDePasseSolide2026!',
            'role': 'admin',
        }
        response = self.api.post('/api/register/', data, format='json')
        self.assertEqual(response.status_code, 400)

        data['role'] = 'client'
        data['password'] = 'short'
        response = self.api.post('/api/register/', data, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertFalse(
            get_user_model().objects.filter(username='new@example.com').exists()
        )

    def test_register_creates_driver_role(self):
        response = self.api.post('/api/register/', {
            'username': 'livreur@example.com',
            'email': 'livreur@example.com',
            'password': 'UnAutreMotDePasseSolide2026!',
            'role': 'livreur',
        }, format='json')
        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data['role'], 'livreur')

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