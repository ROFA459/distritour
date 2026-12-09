# DistriTour — applications Flutter

Le frontend est divisé en deux applications autonomes et un package partagé :

- `apps/client` : application commerçant (`com.distritour.distritour_client`).
- `apps/livreur` : application livreur (`com.distritour.distritour_livreur`).
- `packages/shared` : authentification, modèle utilisateur, API, thème et widgets
  communs.

Les deux applications utilisent `packages/shared` via une dépendance locale
(`../../packages/shared`). La connexion vérifie le rôle du compte auprès de
l’API avant de conserver les jetons : `merchant` pour l’application commerçant
et `driver` pour l’application livreur. La connexion à l’API conserve l’URL
configurable `API_BASE_URL` (par défaut `http://127.0.0.1:8001`).

## Authentification JWT

Le frontend suit le contrat du service `administration` :

- Connexion : `POST /api/login/` avec `username` et `password`.
- Le service retourne `access`, `refresh`, `user_id` et `role`.
- Les jetons sont conservés dans le stockage sécurisé de l’appareil.
- Les requêtes protégées ajoutent le jeton d’accès dans l’en-tête
  `Authorization: Bearer <access>`.
- Le rôle serveur `client` correspond à l’app Commerçant et `livreur` à l’app
  Livreur. Un compte du mauvais rôle n’est pas connecté.
- Inscription : `POST /api/register/` crée un compte `client` ou `livreur`;
  après la création, Flutter se connecte pour recevoir ses jetons.
- À l’expiration du jeton d’accès ou si l’API retourne `401`, la session locale
  est supprimée. Le README administration ne documente pas de route de
  rafraîchissement JWT; une nouvelle connexion est donc requise après expiration.

## Installer les dépendances

Depuis la racine du dépôt, exécuter une fois par projet :

```powershell
Push-Location packages\shared
flutter pub get
Pop-Location

Push-Location apps\client
flutter pub get
Pop-Location

Push-Location apps\livreur
flutter pub get
Pop-Location
```

## Lancer les applications

```powershell
Push-Location apps\client
flutter run -d windows
Pop-Location

Push-Location apps\livreur
flutter run -d windows
Pop-Location
```

Pour un téléphone ou un émulateur, remplacez `windows` par la cible Flutter et
fournissez l’adresse réseau du serveur, par exemple :

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8001
```

## Analyser le code

```powershell
Push-Location packages\shared
flutter analyze
Pop-Location

Push-Location apps\client
flutter analyze
Pop-Location

Push-Location apps\livreur
flutter analyze
Pop-Location
```
