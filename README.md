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
`driver` pour l’espace distributeur. L’URL de l’API peut être fixée avec
`--dart-define=API_URL=http://…`. Sans elle, l’app essaie dans l’ordre la
dernière adresse qui a répondu, la passerelle Tailscale de production
(`100.109.241.111:8088`, puis le port 80), `10.0.2.2:8088` (émulateur Android)
et `127.0.0.1:8088` (bureau). L’adresse qui répond est mémorisée.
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

## Parcours principal : du stock du distributeur à la livraison

1. **Le distributeur publie un produit** dans *Mon stock* (nom, conditionnement,
   unité, quantité, seuil d'alerte). Son stock est son catalogue.
2. **Le commerçant le voit** dans *Nouvelle demande → Ajouter un produit* : le
   catalogue liste les produits de tous les distributeurs, avec le nom du
   distributeur, la distance et la quantité encore disponible. Un produit en
   rupture ne peut pas être ajouté.
3. **Le commerçant choisit la quantité** dont il a besoin, bornée par ce qui
   reste. Une demande s'adresse à un seul distributeur : elle part avec son
   `distributeur_id` et l'identifiant catalogue de chaque ligne.
4. **Le distributeur réserve la quantité** en acceptant : les quantités sont
   retirées de son stock d'un seul coup (toutes les lignes ou aucune) et
   journalisées en « réservation demande #N ». Si le stock ne suffit plus,
   l'acceptation est annulée et la demande reste ouverte pour le commerçant.
   Libérer la demande, ou son annulation par le commerçant, rend les quantités.
5. **Il livre** : *Ma tournée* ordonne les arrêts (trajet optimisé), puis
   **confirme la livraison** arrêt par arrêt. Le commerçant est notifié à chaque
   étape et peut évaluer après la livraison.

## Lancer le backend sans Docker (Windows)

Si Docker n'est pas démarré, les trois services tournent en direct sur SQLite,
avec une passerelle qui remplace Traefik :

```powershell
cd services
python reset_dev_db.py                       # bases vierges (optionnel)
start.bat                                    # auth 8000, client 8001, livreur 8002
python dev_gateway.py                        # un seul port : 8088
python test_api.py gateway                   # scénario complet de bout en bout
```

`dev_gateway.py` route par préfixe comme Traefik (`/api/auth` → 8000,
`/api/demandes` et `/api/notifications` → 8001, `/api/stock`, `/api/tournee` et
`/api/catalogue` → 8002). Sans RabbitMQ, les notifications sont écrites
directement en base au lieu d'être perdues.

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

```powershell
flutter run --dart-define=API_URL=http://10.0.2.2:8088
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
