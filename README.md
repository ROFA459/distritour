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
URLs des services configurables avec `API_AUTH_BASE_URL`,
`API_CLIENT_BASE_URL` et `API_LIVREUR_BASE_URL`. Les valeurs par défaut
pointent directement, via Tailscale, vers les trois serveurs d'application;
`API_BASE_URL` reste disponible comme passerelle de repli.

## Déploiement 4 serveurs via Tailscale

Sur chaque serveur, copier `services\.env.example` vers `services\.env` et
utiliser le même fichier `.env` sur tous les serveurs. Il contient les
adresses Tailscale de cette installation :

| Serveur | Variable | IP |
|---|---|---|
| 1 (infra, toi) | `INFRA_IP` | `100.109.241.111` |
| 2 (auth, toi) | `AUTH_TAILSCALE_IP` | `100.127.193.109` |
| 3 (client, ami) | `CLIENT_TAILSCALE_IP` | `100.97.98.52` |
| 4 (livreur, ami) | `LIVREUR_TAILSCALE_IP` | `100.86.107.34` |

Garder le même `DB_PASSWORD` partout. Ne pas utiliser d’adresse LAN ou Docker
pour l’enregistrement Consul.

Lancer les fichiers Compose depuis `services` :

| Serveur | Services | Commande |
|---|---|---|
| 1 (toi) | PostgreSQL, RabbitMQ, Consul, Traefik | `docker compose -f docker-compose.server1.yml up -d` |
| 2 (toi) | auth | `docker compose -f docker-compose.server2.yml up -d --build` |
| 3 (ami) | client, worker, expirer | `docker compose -f docker-compose.server3.yml up -d --build` |
| 4 (ami) | livreur | `docker compose -f docker-compose.server4.yml up -d --build` |

Autoriser sur Tailscale/firewall les ports `5432`, `5672`, `8500` entre serveurs,
et le port `8088` entre Flutter et le serveur infra. Vérifier que PostgreSQL
et Consul sur le serveur 1 sont prêts avant de démarrer les services 2–4.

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
flutter run -d windows --dart-define=API_BASE_URL=http://100.109.241.111:8088
Pop-Location
```

Le téléphone doit aussi être connecté au même tailnet. Au besoin, chaque
adresse de service peut être remplacée avec les `--dart-define` correspondants.
Pour Android Emulator avec un backend local, remplacer les trois adresses par
`http://10.0.2.2:8000`, `http://10.0.2.2:8001`, et
`http://10.0.2.2:8002`.


## Analyser le code

```powershell
Push-Location packages\shared
flutter analyze
Pop-Location

Push-Location apps\client
flutter analyze
Pop-Location
```
