"""Full scenario (client + livreur). Start the services first, then: python test_api.py   (or: python test_api.py gateway)
Optional env: MAX_DEMANDES (same value as the server) to test the capacity limit."""
import os
import sys
import time

import requests

A, C, L = "http://127.0.0.1:8000/api/auth", "http://127.0.0.1:8001/api", "http://127.0.0.1:8002/api"
if "gateway" in sys.argv:  # everything through Traefik
    A, C, L = "http://127.0.0.1:8088/api/auth", "http://127.0.0.1:8088/api", "http://127.0.0.1:8088/api"
n = int(time.time())
PASSWORD = "Distri!2026pass"


def check(label, r, code):
    ok = r.status_code == code
    print("OK  " if ok else "FAIL", label, r.status_code)
    assert ok, r.text
    return r.json() if r.content else None


def compte(nom, role, **extra):
    d = {"username": f"{nom}{n}", "password": PASSWORD, "role": role, **extra}
    check(f"register {nom}", requests.post(f"{A}/register/", json=d), 201)
    token = check(f"login {nom}", requests.post(f"{A}/login/", json=d), 200)["access"]
    return {"Authorization": f"Bearer {token}"}


def demande(headers, lat=36.76, lng=3.05, produit="Eau", quantite=10, **extra):
    d = {"lignes": [{"produit": produit, "quantite": quantite, "unite": "caisse"}], "lat": lat, "lng": lng, **extra}
    return check("create demande", requests.post(f"{C}/demandes/", headers=headers, json=d), 201)


def ouvertes(headers, rayon=10):
    r = requests.get(f"{C}/demandes/", headers=headers, params={"lat": 36.75, "lng": 3.04, "rayon": rayon})
    return [d["id"] for d in check(f"open list rayon={rayon}", r, 200)]


# ---------- accounts ----------
check("cannot register with another role", requests.post(f"{A}/register/", json={"username": f"x{n}", "password": PASSWORD, "role": "admin"}), 400)
c = compte("commerce", "client", nom_commerce="Epicerie Test", adresse="Rue 1", telephone="0555000001", horaires="8h-20h", lat=36.76, lng=3.05, langue="ar")
c2 = compte("commerce2", "client")
l1 = compte("livreur", "livreur", first_name="Livreur Test", telephone="0555000002", vehicule="Camion", capacite=500, rayon_km=20)
l2 = compte("autre", "livreur")
me = check("profile", requests.get(f"{A}/me/", headers=c), 200)
assert me["nom_commerce"] == "Epicerie Test" and me["langue"] == "ar"
check("update profile", requests.patch(f"{A}/me/", headers=c, json={"horaires": "7h-21h"}), 200)
check("bad position refused", requests.patch(f"{A}/me/", headers=c, json={"lat": 120}), 400)

# ---------- create / update (RG2) ----------
d1 = demande(c, urgence="aujourdhui", remarque="svp tôt")
assert d1["commerce_nom"] == "Epicerie Test"
assert d1["commerce_adresse"] == "Rue 1"
assert d1["commerce_tel"] == "0555000001"
assert d1["livreur_tel"] == ""
check("no product refused", requests.post(f"{C}/demandes/", headers=c, json={"lignes": [], "lat": 1, "lng": 1}), 400)
check("quantity 0 refused", requests.post(f"{C}/demandes/", headers=c, json={"lignes": [{"produit": "x", "quantite": 0}], "lat": 1, "lng": 1}), 400)
check("livreur cannot create", requests.post(f"{C}/demandes/", headers=l1, json={"lignes": [{"produit": "x", "quantite": 1}], "lat": 1, "lng": 1}), 403)
u = check("update lines", requests.patch(f"{C}/demandes/{d1['id']}/", headers=c, json={"lignes": [{"produit": "Eau", "quantite": 12}, {"produit": "Lait", "quantite": 5}]}), 200)
assert len(u["lignes"]) == 2

# ---------- nearby requests (FP4 / RG3) ----------
d1b = demande(c, lat=36.80, lng=3.10, produit="Pain")   # ~8 km away
df = demande(c2, lat=36.0, lng=3.0, produit="Riz")      # ~85 km away
check("lat/lng required", requests.get(f"{C}/demandes/", headers=l1), 400)
assert ouvertes(l1, 3) == [d1["id"]]
assert ouvertes(l1, 20) == [d1["id"], d1b["id"]], "sorted by distance"
assert df["id"] not in ouvertes(l1, 50)
open_for_driver = requests.get(f"{C}/demandes/{d1['id']}/", headers=l1).json()
assert "commerce_tel" not in open_for_driver, "shop phone is private before acceptance"
check("driver capacity endpoint", requests.get(f"{C}/demandes/capacite/", headers=l1), 200)
check("client cannot read driver capacity", requests.get(f"{C}/demandes/capacite/", headers=c), 403)

# ---------- exclusive acceptance (RG4 / RG5) ----------
check("accept", requests.post(f"{C}/demandes/{d1['id']}/accepter/", headers=l1), 200)
accepted_for_driver = requests.get(f"{C}/demandes/{d1['id']}/", headers=l1).json()
assert accepted_for_driver["commerce_tel"] == "0555000001"
assert "livreur_tel" not in accepted_for_driver
accepted_for_client = requests.get(f"{C}/demandes/{d1['id']}/", headers=c).json()
assert accepted_for_client["livreur_tel"] == "0555000002"
check("second accept refused", requests.post(f"{C}/demandes/{d1['id']}/accepter/", headers=l2), 409)
assert d1["id"] not in ouvertes(l2, 20), "disappears from the other livreurs"
check("no edit after accept", requests.patch(f"{C}/demandes/{d1['id']}/", headers=c, json={"remarque": "x"}), 409)
check("cancel after accept needs a reason", requests.post(f"{C}/demandes/{d1['id']}/annuler/", headers=c), 400)

# ---------- cancel with reason notifies the livreur (RG7) ----------
check("l2 accepts d1b", requests.post(f"{C}/demandes/{d1b['id']}/accepter/", headers=l2), 200)
check("cancel with reason", requests.post(f"{C}/demandes/{d1b['id']}/annuler/", headers=c, json={"motif": "plus besoin"}), 200)

# ---------- release (fiche FP5) ----------
d3 = demande(c, produit="Sucre")
check("accept d3", requests.post(f"{C}/demandes/{d3['id']}/accepter/", headers=l1), 200)
check("release d3", requests.post(f"{C}/demandes/{d3['id']}/liberer/", headers=l1), 200)
assert d3["id"] in ouvertes(l2, 20), "back in the list"
check("cancel open request", requests.delete(f"{C}/demandes/{d3['id']}/", headers=c), 204)

# ---------- capacity (RG6) ----------
MAX = int(os.getenv("MAX_DEMANDES", "0"))
d4 = demande(c, produit="Huile")
check("accept d4", requests.post(f"{C}/demandes/{d4['id']}/accepter/", headers=l1), 200)
if MAX == 2:  # l1 now holds d1 and d4
    d5 = demande(c, produit="Thé")
    check("capacity limit", requests.post(f"{C}/demandes/{d5['id']}/accepter/", headers=l1), 409)
    check("cancel d5", requests.delete(f"{C}/demandes/{d5['id']}/", headers=c), 204)

# ---------- tour ----------
assert {x["id"] for x in requests.get(f"{C}/demandes/acceptees/", headers=l1).json()} == {d1["id"], d4["id"]}
check("start tour", requests.post(f"{C}/demandes/demarrer/", headers=l1), 200)
assert requests.get(f"{C}/demandes/{d1['id']}/", headers=c).json()["statut"] == "en_cours"
t = check("tournee", requests.get(f"{L}/tournee/?lat=36.75&lng=3.04", headers=l1), 200)
assert {s["id"] for s in t["stops"]} == {d1["id"], d4["id"]}
assert t["distance_km"] <= t["distance_non_optimisee_km"] and t["algorithme"] == "exact"
print("     tour:", t["distance_km"], "km vs", t["distance_non_optimisee_km"], "km unoptimised, source", t["source"])
check("tournee loop", requests.get(f"{L}/tournee/?lat=36.75&lng=3.04&boucle=1", headers=l1), 200)
check("client cannot use tournee", requests.get(f"{L}/tournee/?lat=1&lng=1", headers=c), 403)

# ---------- delivery + evaluation (FP11 / RG11) ----------
check("deliver", requests.post(f"{C}/demandes/{d1['id']}/livrer/", headers=l1), 200)
check("deliver twice refused", requests.post(f"{C}/demandes/{d1['id']}/livrer/", headers=l1), 409)
check("other livreur cannot deliver", requests.post(f"{C}/demandes/{d4['id']}/livrer/", headers=l2), 409)
check("rate before delivery refused", requests.post(f"{C}/demandes/{d4['id']}/evaluer/", headers=c, json={"note": 5}), 409)
check("bad rating", requests.post(f"{C}/demandes/{d1['id']}/evaluer/", headers=c, json={"note": 9}), 400)
check("client rates", requests.post(f"{C}/demandes/{d1['id']}/evaluer/", headers=c, json={"note": 5, "commentaire": "top"}), 201)
assert requests.get(f"{C}/demandes/{d1['id']}/", headers=c).json()["evaluee"] is True
check("rate twice refused", requests.post(f"{C}/demandes/{d1['id']}/evaluer/", headers=c, json={"note": 4}), 409)
check("livreur rates", requests.post(f"{C}/demandes/{d1['id']}/evaluer/", headers=l1, json={"note": 4}), 201)
check("stranger cannot rate", requests.post(f"{C}/demandes/{d1['id']}/evaluer/", headers=l2, json={"note": 4}), 409)
received = check("received evaluations", requests.get(f"{C}/demandes/evaluations/", headers=l1), 200)
assert received["total"] == 1 and received["moyenne"] == 5

# ---------- history / stats / notifications ----------
hist = {x["id"]: x["statut"] for x in check("history client", requests.get(f"{C}/demandes/historique/", headers=c), 200)}
assert hist[d1["id"]] == "livree" and hist[d1b["id"]] == "annulee" and hist[d3["id"]] == "annulee"
assert [x["id"] for x in check("history livreur", requests.get(f"{C}/demandes/historique/", headers=l1), 200)] == [d1["id"]]
assert check("stats", requests.get(f"{C}/demandes/stats/", headers=c), 200)["livree"] == 1
time.sleep(3)  # let the worker read the queue
notifs = check("notifications", requests.get(f"{C}/notifications/", headers=c), 200)
assert len(notifs) >= 4, "accepted, released, tour, delivered..."
lue = check("mark read", requests.post(f"{C}/notifications/{notifs[0]['id']}/lire/", headers=c), 200)
assert lue["lue"] is True
assert any("annulée" in x["message"] for x in requests.get(f"{C}/notifications/", headers=l2).json()), "livreur told about the cancellation"

# ---------- stock for shops AND distributors (FP14) ----------
s = check("shop adds product", requests.post(f"{L}/stock/", headers=c, json={"produit": "Eau", "quantite": 5, "seuil_min": 10}), 201)
assert s["faible"] is True
check("duplicate product refused", requests.post(f"{L}/stock/", headers=c, json={"produit": "eau", "quantite": 1}), 400)
check("negative quantity refused", requests.post(f"{L}/stock/", headers=c, json={"produit": "Lait", "quantite": -3}), 400)
sl = check("livreur adds product", requests.post(f"{L}/stock/", headers=l1, json={"produit": "Eau", "quantite": 50}), 201)
shop_stock = check("shop sees distributor stock", requests.get(f"{L}/stock/", headers=c), 200)
assert any(p["id"] == sl["id"] for p in shop_stock)
check("cannot go below zero", requests.post(f"{L}/stock/{sl['id']}/ajuster/", headers=l1, json={"delta": -60}), 400)
a = check("after delivery -20", requests.post(f"{L}/stock/{sl['id']}/ajuster/", headers=l1, json={"delta": -20, "raison": "livraison"}), 200)
assert a["quantite"] == 30
check("manual edit", requests.patch(f"{L}/stock/{s['id']}/", headers=c, json={"quantite": 15}), 200)
check("low stock filter", requests.get(f"{L}/stock/?faible=1", headers=c), 200)
assert len(requests.get(f"{L}/stock/?faible=1", headers=l1).json()) == 0
assert len(check("movements", requests.get(f"{L}/stock/{sl['id']}/mouvements/", headers=l1), 200)) == 2
check("other owner cannot see it", requests.get(f"{L}/stock/{sl['id']}/", headers=l2), 404)
check("delete product", requests.delete(f"{L}/stock/{sl['id']}/", headers=l1), 204)

# ---------- catalogue: the distributor publishes, the shop orders (FP3 / FP5 / RG18) ----------
def identifiant(headers):
    return requests.get(f"{A}/me/", headers=headers).json()["id"]


id_l1 = identifiant(l1)
check("livreur positions himself", requests.patch(f"{A}/me/", headers=l1, json={"lat": 36.78, "lng": 3.06}), 200)
lait = check("livreur publishes Lait", requests.post(f"{L}/stock/", headers=l1,
             json={"produit": "Lait UHT", "quantite": 40, "seuil_min": 5, "unite": "carton", "description": "12 x 1 L"}), 201)
huile = check("livreur publishes Huile", requests.post(f"{L}/stock/", headers=l1,
              json={"produit": "Huile", "quantite": 5, "seuil_min": 2, "unite": "bidon"}), 201)

cat = check("shop reads the catalogue", requests.get(f"{L}/catalogue/", headers=c), 200)
references = {p["id"]: p for p in cat}
assert lait["id"] in references and huile["id"] in references, "the published products show up"
assert s["id"] not in references, "the shop does not see its own stock in the catalogue"
assert references[lait["id"]]["distributeur_id"] == id_l1
assert references[lait["id"]]["distributeur_nom"] == "Livreur Test"
assert references[lait["id"]]["unite"] == "carton"
assert "seuil_min" not in references[lait["id"]], "the alert threshold stays private"
assert [p["produit"] for p in requests.get(f"{L}/catalogue/?q=lait", headers=c).json()] == ["Lait UHT"]
assert all(p["distributeur_id"] == id_l1 for p in requests.get(f"{L}/catalogue/", headers=c, params={"distributeur": id_l1}).json())
situe = requests.get(f"{L}/catalogue/?lat=36.76&lng=3.05", headers=c).json()
assert all(p["distance_km"] is not None for p in situe), "distance added when the shop gives its position"

# the shop chooses the quantity it needs, the request is addressed to that distributor
def commande(produit, quantite, headers=c, distributeur=id_l1, code=201):
    corps = {"lignes": [{"produit": produit["produit"], "produit_id": produit["id"],
                         "quantite": quantite, "unite": produit["unite"]}],
             "lat": 36.76, "lng": 3.05, "distributeur_id": distributeur}
    return check(f"order {quantite} x {produit['produit']}", requests.post(f"{C}/demandes/", headers=headers, json=corps), code)


check("catalogue line without distributeur_id refused", requests.post(f"{C}/demandes/", headers=c, json={
    "lignes": [{"produit": "Lait UHT", "produit_id": lait["id"], "quantite": 1}], "lat": 36.76, "lng": 3.05}), 400)
dcat = commande(lait, 10)
assert dcat["distributeur_id"] == id_l1 and dcat["lignes"][0]["produit_id"] == lait["id"]

# RG5: addressed to one distributor, invisible to the others
assert dcat["id"] not in ouvertes(l2, 50), "an addressed request stays out of the other lists"
check("another livreur cannot accept", requests.post(f"{C}/demandes/{dcat['id']}/accepter/", headers=l2), 403)
assert dcat["id"] in ouvertes(l1, 1), "visible to its distributor whatever the radius"

# RG18: accepting holds the quantity on the distributor's stock
check("the addressed livreur accepts", requests.post(f"{C}/demandes/{dcat['id']}/accepter/", headers=l1), 200)
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 30, "10 held"
mouvements = requests.get(f"{L}/stock/{lait['id']}/mouvements/", headers=l1).json()
assert mouvements[0]["delta"] == -10 and "réservation" in mouvements[0]["raison"]
assert requests.get(f"{L}/catalogue/", headers=c).json()
assert next(p for p in requests.get(f"{L}/catalogue/", headers=c).json() if p["id"] == lait["id"])["quantite"] == 30

# releasing gives the quantity back
check("release", requests.post(f"{C}/demandes/{dcat['id']}/liberer/", headers=l1), 200)
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 40, "quantity given back"
check("accept again", requests.post(f"{C}/demandes/{dcat['id']}/accepter/", headers=l1), 200)
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 30

# RG16: a request larger than the stock cannot be accepted, and stays open
trop = commande(huile, 99)
refus = requests.post(f"{C}/demandes/{trop['id']}/accepter/", headers=l1)
check("not enough stock", refus, 409)
assert "Huile" in refus.json()["detail"], refus.text
assert requests.get(f"{C}/demandes/{trop['id']}/", headers=c).json()["statut"] == "en_attente", "acceptance rolled back"
assert requests.get(f"{L}/stock/{huile['id']}/", headers=l1).json()["quantite"] == 5, "stock untouched"
check("cancel the oversized order", requests.delete(f"{C}/demandes/{trop['id']}/", headers=c), 204)

# a cancellation after acceptance gives the held quantity back too
autre = commande(lait, 4)
check("accept the second order", requests.post(f"{C}/demandes/{autre['id']}/accepter/", headers=l1), 200)
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 26
check("shop cancels", requests.post(f"{C}/demandes/{autre['id']}/annuler/", headers=c, json={"motif": "erreur"}), 200)
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 30, "4 given back"

# delivery: the held quantity is now sold, the stock does not move again
check("start the tour", requests.post(f"{C}/demandes/demarrer/", headers=l1), 200)
check("deliver the catalogue order", requests.post(f"{C}/demandes/{dcat['id']}/livrer/", headers=l1), 200)
assert requests.get(f"{C}/demandes/{dcat['id']}/", headers=c).json()["statut"] == "livree"
assert requests.get(f"{L}/stock/{lait['id']}/", headers=l1).json()["quantite"] == 30, "stock already deducted at acceptance"
check("rate the catalogue order", requests.post(f"{C}/demandes/{dcat['id']}/evaluer/", headers=c, json={"note": 5}), 201)

# ---------- delete account (FC4) ----------
tmp = {"username": f"tmp{n}", "password": PASSWORD, "role": "client"}
check("register tmp", requests.post(f"{A}/register/", json=tmp), 201)
h = {"Authorization": "Bearer " + requests.post(f"{A}/login/", json=tmp).json()["access"]}
check("delete account", requests.delete(f"{A}/me/", headers=h), 204)
check("login after deletion", requests.post(f"{A}/login/", json=tmp), 401)

check("no token refused", requests.get(f"{C}/demandes/"), 401)
print("ALL GOOD")
