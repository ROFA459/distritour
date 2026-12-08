# DistriTour backend

| Service | Port | Endpoints |
|---|---|---|
| auth_service | 8000 | POST /api/auth/register/ {username, password, role: client or livreur, telephone, lat, lng}<br>POST /api/auth/login/ {username, password} -> {access, refresh, id, role, lat, lng}<br>POST /api/auth/refresh/<br>GET, PATCH /api/auth/me/ |
| client_service | 8001 | GET, POST /api/demandes/ {produits, urgence: normal or urgent, lat, lng}<br>PATCH, DELETE /api/demandes/{id}/<br>GET /api/demandes/acceptees/<br>POST /api/demandes/{id}/accepter/<br>POST /api/demandes/{id}/livrer/<br>GET /api/notifications/ |
| livreur_service | 8002 | GET, POST /api/stock/ {produit, quantite}<br>PATCH, DELETE /api/stock/{id}/<br>GET /api/tournee/?lat=..&lng=.. |

All calls except register and login need the header: `Authorization: Bearer <access>`
Android emulator: use 10.0.2.2 instead of 127.0.0.1
