# Service administration — DistriTour

Service Django indépendant sur le port `8001`. Il possède sa propre base
PostgreSQL et expose les comptes, l'authentification JWT et le catalogue.

## Installation locale (PowerShell)

Depuis la racine du dépôt :

```powershell
Set-Location administration
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
docker compose up -d db
```

Le fichier `.env` configure PostgreSQL (`127.0.0.1:5433` par défaut).
`USE_SQLITE=True` est disponible pour le développement local sans PostgreSQL.
En production, définir des clés secrètes distinctes et garder la même
`JWT_SIGNING_KEY` dans les trois services.

```powershell
python manage.py migrate
python manage.py seed_demo
python manage.py runserver 127.0.0.1:8001
```

La commande `seed_demo` crée, si absents, les comptes `admin`, `client1` et
`livreur1` (mot de passe de démonstration `demo1234`) ainsi que des produits.
L'interface d'administration est disponible sur
`http://127.0.0.1:8001/admin/`.

## API pour Flutter

Les routes catalogue nécessitent `Authorization: Bearer <access>`.

Création de compte (sans authentification) :

```http
POST http://127.0.0.1:8001/api/register/
Content-Type: application/json

{
  "username": "commerce@example.com",
  "email": "commerce@example.com",
  "password": "UnMotDePasseSolide2026!",
  "first_name": "Mon",
  "last_name": "Commerce",
  "role": "client"
}
```

Le rôle `client` est utilisé par l’application Commerçant et `livreur` par
l’application Livreur. Les rôles administrateur ne sont pas acceptés. En cas
de succès, la route retourne HTTP 201 et les données publiques du compte;
Flutter se connecte ensuite sur `/api/login/` pour obtenir les jetons JWT.
Les noms d’utilisateur et adresses e-mail doivent être uniques; les mots de
passe respectent les validateurs Django configurés.

Connexion :

```http
POST http://127.0.0.1:8001/api/login/
Content-Type: application/json

{"username":"client1","password":"demo1234"}
```

Réponse (les jetons sont abrégés ici) :

```json
{
  "access": "<JWT>",
  "refresh": "<JWT>",
  "user_id": 2,
  "role": "client",
  "adresse": "45 Rue Didouche Mourad, Alger",
  "lat": "36.765300",
  "lng": "3.047200"
}
```

Catalogue :

```http
GET http://127.0.0.1:8001/api/produits/
Authorization: Bearer <access>
```

```json
[
  {"id": 1, "nom": "Casque Bluetooth", "prix": "4500.00", "disponible": true},
  {"id": 2, "nom": "Chargeur USB-C", "prix": "900.00", "disponible": true}
]
```

Un produit individuel est disponible sur
`GET http://127.0.0.1:8001/api/produits/{id}/`. La liste masque les produits
indisponibles; le détail permet de consulter un produit par identifiant.

## Vérification

```powershell
python manage.py check
python manage.py test core
```
