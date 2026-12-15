# DistriTour backend (client = commerçant, livreur = distributeur)

En déploiement 4 serveurs, Flutter contacte directement les adresses Tailscale
des services : auth `100.127.193.109:8000`, client `100.97.98.52:8001`, et
livreur `100.86.107.34:8002`. Consul est utilisé par le service livreur pour
appeler client lors du calcul de tournée. L’infrastructure/Traefik est sur
`100.109.241.111`; les fichiers Compose annoncent les IP Tailscale pour éviter
les adresses LAN telles que `192.168.x.x`.

En développement local avec l’infrastructure lancée sur le même PC, utilisez
`http://127.0.0.1:8088` (Windows) ou `http://10.0.2.2:8088` (Android Emulator).
All calls except register and login need the header `Authorization: Bearer <access>`.
Errors: 400 invalid data, 401 no token, 403 wrong role, 409 conflict ("Demande déjà prise", "Limite de capacité atteinte"...).

## auth_service (8000)
| Call | Body / result |
|---|---|
| POST /api/auth/register/ | {username, password, role: "client" or "livreur", telephone, langue: "fr" or "ar", lat, lng, nom_commerce, adresse, horaires (client), vehicule, capacite, rayon_km 1..50 (livreur)} |
| POST /api/auth/login/ | {username, password} -> {access, refresh, id, role, ...profile} |
| POST /api/auth/refresh/ | {refresh} -> {access} |
| GET, PATCH /api/auth/me/ | profile |
| DELETE /api/auth/me/ | delete my account |
| GET /api/auth/livreurs/ | public cards of the distributors {id, nom, telephone, vehicule, capacite, rayon_km, lat, lng}; `?ids=1,2` limits it (used by the catalogue) |

## client_service (8001)
Request JSON: `{id, distributeur_id, urgence: "aujourdhui" | "48h" | "aucune", remarque, lat, lng, statut, motif_annulation, expire_at, distance_km, lignes: [{produit, produit_id, quantite > 0, unite}]}`
Statuses: en_attente, acceptee, en_cours, livree, annulee, expiree. An open request expires after 24 h.

`distributeur_id` addresses the request to one distributor: it is then visible to
them alone, whatever the radius, and no other distributor can accept it. It is
mandatory as soon as a line carries a `produit_id` (a product taken from the
catalogue). Without it the request stays open to every distributor in the radius,
as before.

| Who | Call | What |
|---|---|---|
| client | POST /api/demandes/ | create {lignes (at least 1), urgence, remarque, lat, lng, distributeur_id} |
| client | GET /api/demandes/?statut=en_attente | my requests |
| client | PATCH /api/demandes/{id}/ | edit (only while en_attente) |
| client | DELETE /api/demandes/{id}/ | cancel an open request |
| client | POST /api/demandes/{id}/annuler/ | cancel after acceptance {motif} (the livreur is notified, the held quantities come back) |
| livreur | GET /api/demandes/?lat=..&lng=..&rayon=10 | open requests in the radius (1..50 km), nearest first |
| livreur | POST /api/demandes/{id}/accepter/ | 409 if already taken, capacity reached or stock too low; 403 if addressed to someone else. Catalogue lines are held on the distributor's stock; if the hold fails the acceptance is undone |
| livreur | POST /api/demandes/{id}/liberer/ | give it back (before the tour starts), the held quantities come back |
| livreur | GET /api/demandes/acceptees/ | my accepted requests |
| livreur | POST /api/demandes/demarrer/ | start the tour (accepted -> en_cours, shops notified) |
| livreur | POST /api/demandes/{id}/livrer/ | delivered |
| both | GET /api/demandes/historique/ | past requests |
| both | GET /api/demandes/stats/ | counters per status {"livree": 3, ...} |
| both | POST /api/demandes/{id}/evaluer/ | after delivery {note 1..5, commentaire}, once per party |
| both | GET /api/demandes/evaluations/ | received ratings, total, and average |
| livreur | GET /api/demandes/capacite/ | active requests and the configured maximum |
| both | GET /api/notifications/ | my notifications {id, message, lue, created_at} |
| both | POST /api/notifications/{id}/lire/ | mark as read |

## livreur_service (8002)
| Who | Call | What |
|---|---|---|
| livreur | GET /api/tournee/?lat=..&lng=..&boucle=1 | optimised tour: {stops (ordered), distance_km, distance_non_optimisee_km, gain_km, algorithme, source: "osrm" or "haversine", avertissement}. boucle=1 returns to the start |
| both | GET, POST /api/stock/ | my products {produit, description, unite, quantite >= 0, seuil_min}; `faible: true` = low stock alert. A distributor's products are what shops see in the catalogue |
| client | GET /api/catalogue/ | products published by the distributors {id, produit, description, unite, quantite, distributeur_id, distributeur_nom, distributeur_tel, distributeur_vehicule, distance_km}; filters `q`, `distributeur`, `lat`/`lng`, `disponible=0` |
| livreur | POST /api/stock/reserver/ | hold {demande_id, lignes: [{produit_id, quantite}]} on my stock, all lines or none (409 if one is short) |
| livreur | POST /api/stock/liberer/ | give the held quantities back |
| both | GET /api/stock/ | client sees their own stock and products entered by distributors; distributor sees their own stock |
| both | POST /api/stock/ | add a product to the signed-in user's stock {produit, description, quantite >= 0, seuil_min}; `faible: true` = low stock alert |
| both | GET /api/stock/?faible=1 | only low-stock products |
| both | PATCH, DELETE /api/stock/{id}/ | edit / delete |
| both | POST /api/stock/{id}/ajuster/ | {delta: -5, raison} after a delivery, refused if it goes below 0 |
| both | GET /api/stock/{id}/mouvements/ | history of quantity changes |

Accepting a catalogue request makes `client_service` call `POST /api/stock/reserver/`
on `livreur_service` to hold the quantities, and `/api/stock/liberer/` when the
request is released or cancelled. Because a shop cancelling its own request may not
touch a distributor's stock with its token, these two calls carry the shared
`SERVICE_TOKEN` header plus the `owner_id` they act for; the same value must be set
on both services (the default matches, so nothing to configure for a local run).

The client service reads the authenticated profile from `auth_service` when creating or accepting a request. Set `AUTH_URL` for local runs without Consul; Docker deployment resolves `auth` through service discovery.

Request snapshots include the shop's name, address, and phone and the accepting distributor's name, phone, and vehicle. A distributor sees the shop phone only for their own accepted requests; the shop sees its assigned distributor's contact.
