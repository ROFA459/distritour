"""Full scenario. Start the 3 services first, then: python test_api.py"""
import sys
import time

import requests

A, C, L = "http://127.0.0.1:8000/api/auth", "http://127.0.0.1:8001/api", "http://127.0.0.1:8002/api"
if "gateway" in sys.argv:  # everything through Traefik
    A, C, L = "http://127.0.0.1:8088/api/auth", "http://127.0.0.1:8088/api", "http://127.0.0.1:8088/api"
n = int(time.time())


def check(label, r, code):
    print("OK  " if r.status_code == code else "FAIL", label, r.status_code)
    assert r.status_code == code, r.text
    return r.json() if r.content else None


def compte(nom, role):
    d = {"username": f"{nom}{n}", "password": "Distri!2026pass", "role": role}
    check(f"register {nom}", requests.post(f"{A}/register/", json=d), 201)
    token = check(f"login {nom}", requests.post(f"{A}/login/", json=d), 200)["access"]
    return {"Authorization": f"Bearer {token}"}


client, liv1, liv2 = compte("client", "client"), compte("livreur", "livreur"), compte("autre", "livreur")
d = check("create demande", requests.post(f"{C}/demandes/", headers=client,
          json={"produits": "Eau x10", "lat": 36.76, "lng": 3.05}), 201)
url = f"{C}/demandes/{d['id']}/"
check("update demande", requests.patch(url, headers=client, json={"urgence": "urgent"}), 200)
check("livreur cannot create", requests.post(f"{C}/demandes/", headers=liv1,
      json={"produits": "x", "lat": 1, "lng": 1}), 403)
check("accept", requests.post(url + "accepter/", headers=liv1), 200)
check("second accept refused", requests.post(url + "accepter/", headers=liv2), 409)
check("cannot cancel after accept", requests.delete(url, headers=client), 409)
t = check("tournee", requests.get(f"{L}/tournee/?lat=36.75&lng=3.04", headers=liv1), 200)
assert [s["id"] for s in t["stops"]] == [d["id"]]
check("add stock", requests.post(f"{L}/stock/", headers=liv1, json={"produit": "Eau", "quantite": 50}), 201)
check("deliver", requests.post(url + "livrer/", headers=liv1), 200)
time.sleep(3)  # let the worker read the queue
notifs = check("notifications", requests.get(f"{C}/notifications/", headers=client), 200)
assert len(notifs) == 2, "start RabbitMQ and the worker"
check("no token refused", requests.get(f"{C}/demandes/"), 401)
print("ALL GOOD")
