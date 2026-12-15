"""Register this instance in Consul, with the Traefik routing rules as tags."""
import os
import socket
import time

import requests

CONSUL = os.environ["CONSUL_URL"]
NOM = os.environ["SERVICE_NAME"]
ADRESSE = os.getenv("SERVICE_ADDRESS") or socket.gethostbyname(socket.gethostname())
PORT = int(os.getenv("SERVICE_PORT", "8000"))
REGLES = {
    "auth": "PathPrefix(`/api/auth`)",
    "client": "PathPrefix(`/api/demandes`) || PathPrefix(`/api/notifications`)",
    "livreur": "PathPrefix(`/api/tournee`) || PathPrefix(`/api/stock`) || PathPrefix(`/api/catalogue`)",
}

fiche = {
    "ID": NOM,
    "Name": NOM,
    "Address": ADRESSE,
    "Port": PORT,
    "Tags": ["traefik.enable=true", f"traefik.http.routers.{NOM}.rule={REGLES[NOM]}"],
    "Check": {"HTTP": f"http://{ADRESSE}:{PORT}/health/", "Interval": "10s",
              "DeregisterCriticalServiceAfter": "1m"},
}

for essai in range(30):
    try:
        services = requests.get(f"{CONSUL}/v1/agent/services", timeout=3)
        services.raise_for_status()
        for service_id, service in services.json().items():
            if service.get("Service") == NOM and service_id != NOM:
                requests.put(
                    f"{CONSUL}/v1/agent/service/deregister/{service_id}",
                    timeout=3,
                ).raise_for_status()
        requests.put(f"{CONSUL}/v1/agent/service/register", json=fiche, timeout=3).raise_for_status()
        print("Registered in Consul:", NOM, ADRESSE, PORT)
        break
    except requests.RequestException:
        print("Consul not ready, retry...")
        time.sleep(2)
else:
    raise SystemExit("Consul unreachable")
