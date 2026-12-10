# DistriTour — applications Flutter

L’application unifiée `apps/client` propose les espaces Commerçant et
Distributeur dans une seule interface. Elle réutilise le package partagé
`packages/shared` pour l’authentification, le thème et les composants communs.

- `apps/client` : application unifiée (`com.distritour.distritour_client`),
  démarrage direct sur l’accueil Commerçant (`/accueil`); connexion accessible
  sur `/login`, avec un sélecteur temporaire de rôle.

L’application utilise `packages/shared` via une dépendance locale
(`../../packages/shared`). La connexion vérifie le rôle du compte auprès de
l’API avant de conserver les jetons : `merchant` pour l’espace commerçant et
`driver` pour l’espace distributeur. La connexion à l’API conserve l’URL
configurable `API_BASE_URL` (par défaut `http://127.0.0.1:8088`, le proxy Docker
Traefik).

## Authentification JWT

Le frontend suit le contrat du service `auth` :

- Connexion : `POST /api/auth/login/` avec `username` et `password`.
- Le service retourne `access`, `refresh`, `id` et `role`.
- Les jetons sont conservés dans le stockage sécurisé de l’appareil.
- Les requêtes protégées ajoutent le jeton d’accès dans l’en-tête
  `Authorization: Bearer <access>`.
- Le rôle serveur `client` correspond à l’espace Commerçant et `livreur` à
  l’espace Distributeur. Un compte du mauvais rôle n’est pas connecté.
- Inscription : `POST /api/auth/register/` crée un compte `client` ou `livreur`;
  après la création, Flutter se connecte pour recevoir ses jetons.
- À l’expiration du jeton d’accès ou si l’API retourne `401`, la session locale
  est supprimée. Bien que l’API expose une route de rafraîchissement JWT,
  l’application demande une nouvelle connexion après expiration.

## Installer les dépendances

Depuis la racine du dépôt, exécuter :

```powershell
Push-Location packages\shared
flutter pub get
Pop-Location

Push-Location apps\client
flutter pub get
Pop-Location

```

## Lancer l’application

```powershell
Push-Location apps\client
flutter run -d windows
Pop-Location
```

Pour un téléphone ou un émulateur, remplacez `windows` par la cible Flutter et
fournissez l’adresse réseau du serveur, par exemple :

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8088
```

## Analyser le code

```powershell
Push-Location packages\shared
flutter analyze
Pop-Location

Push-Location apps\client
flutter analyze
Pop-Location
```
