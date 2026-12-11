# DistriTour backend (client = commerçant, livreur = distributeur)

Base URL (emulator): http://10.0.2.2:8088 through Traefik, or ports 8000 / 8001 / 8002 without Docker.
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

## client_service (8001)
Request JSON: `{id, urgence: "aujourdhui" | "48h" | "aucune", remarque, lat, lng, statut, motif_annulation, expire_at, distance_km, lignes: [{produit, quantite > 0, unite}]}`
Statuses: en_attente, acceptee, en_cours, livree, annulee, expiree. An open request expires after 24 h.

| Who | Call | What |
|---|---|---|
| client | POST /api/demandes/ | create {lignes (at least 1), urgence, remarque, lat, lng} |
| client | GET /api/demandes/?statut=en_attente | my requests |
| client | PATCH /api/demandes/{id}/ | edit (only while en_attente) |
| client | DELETE /api/demandes/{id}/ | cancel an open request |
| client | POST /api/demandes/{id}/annuler/ | cancel after acceptance {motif} (the livreur is notified) |
| livreur | GET /api/demandes/?lat=..&lng=..&rayon=10 | open requests in the radius (1..50 km), nearest first |
| livreur | POST /api/demandes/{id}/accepter/ | 409 if already taken or capacity reached |
| livreur | POST /api/demandes/{id}/liberer/ | give it back (before the tour starts) |
| livreur | GET /api/demandes/acceptees/ | my accepted requests |
| livreur | POST /api/demandes/demarrer/ | start the tour (accepted -> en_cours, shops notified) |
| livreur | POST /api/demandes/{id}/livrer/ | delivered |
| both | GET /api/demandes/historique/ | past requests |
| both | GET /api/demandes/stats/ | counters per status {"livree": 3, ...} |
| both | POST /api/demandes/{id}/evaluer/ | after delivery {note 1..5, commentaire}, once per party |
| both | GET /api/notifications/ | my notifications {id, message, lue, created_at} |
| both | POST /api/notifications/{id}/lire/ | mark as read |

## livreur_service (8002)
| Who | Call | What |
|---|---|---|
| livreur | GET /api/tournee/?lat=..&lng=..&boucle=1 | optimised tour: {stops (ordered), distance_km, distance_non_optimisee_km, gain_km, algorithme, source: "osrm" or "haversine", avertissement}. boucle=1 returns to the start |
| both | GET, POST /api/stock/ | my products {produit, description, quantite >= 0, seuil_min}; `faible: true` = low stock alert |
| both | GET /api/stock/?faible=1 | only low-stock products |
| both | PATCH, DELETE /api/stock/{id}/ | edit / delete |
| both | POST /api/stock/{id}/ajuster/ | {delta: -5, raison} after a delivery, refused if it goes below 0 |
| both | GET /api/stock/{id}/mouvements/ | history of quantity changes |
