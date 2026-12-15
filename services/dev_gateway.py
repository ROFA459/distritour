"""Dev gateway: one port in front of the three services, when Docker/Traefik is not there.

    python dev_gateway.py            # listens on 0.0.0.0:8088

The Flutter app talks to a single base URL; this routes by path prefix exactly
like the Traefik + Consul setup does in docker-compose.yml.
"""
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

PORT = int(os.getenv("GATEWAY_PORT", "8088"))
AUTH = os.getenv("AUTH_URL", "http://127.0.0.1:8000")
CLIENT = os.getenv("CLIENT_URL", "http://127.0.0.1:8001")
LIVREUR = os.getenv("LIVREUR_URL", "http://127.0.0.1:8002")

ROUTES = [
    ("/api/auth/", AUTH),
    ("/api/demandes", CLIENT),
    ("/api/notifications", CLIENT),
    ("/api/stock", LIVREUR),
    ("/api/tournee", LIVREUR),
    ("/api/catalogue", LIVREUR),
]
SAUTES = {"host", "connection", "keep-alive", "transfer-encoding", "upgrade", "content-length"}


def cible(chemin):
    for prefixe, base in ROUTES:
        if chemin.startswith(prefixe):
            return base + chemin
    return None


class Passerelle(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _relayer(self):
        url = cible(self.path)
        if url is None:
            return self._repondre(404, b'{"detail":"Route inconnue"}')

        taille = int(self.headers.get("Content-Length") or 0)
        corps = self.rfile.read(taille) if taille else None
        entetes = {k: v for k, v in self.headers.items() if k.lower() not in SAUTES}
        requete = Request(url, data=corps, headers=entetes, method=self.command)
        try:
            with urlopen(requete, timeout=30) as reponse:
                self._repondre(reponse.status, reponse.read(), reponse.headers.get_content_type())
        except HTTPError as erreur:          # the service answered 4xx/5xx: pass it through
            self._repondre(erreur.code, erreur.read(), erreur.headers.get_content_type())
        except (URLError, TimeoutError) as erreur:
            self._repondre(502, f'{{"detail":"Service injoignable: {erreur}"}}'.encode())

    def _repondre(self, code, corps, type_contenu="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", type_contenu)
        self.send_header("Content-Length", str(len(corps)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,PATCH,DELETE,OPTIONS")
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(corps)

    do_GET = do_POST = do_PATCH = do_PUT = do_DELETE = do_HEAD = _relayer

    def do_OPTIONS(self):
        self._repondre(204, b"")

    def log_message(self, format, *args):
        print(f"{self.command} {self.path} -> {args[1] if len(args) > 1 else ''}", flush=True)


if __name__ == "__main__":
    print(f"Gateway http://127.0.0.1:{PORT}  ->  auth {AUTH} | client {CLIENT} | livreur {LIVREUR}", flush=True)
    try:
        ThreadingHTTPServer(("0.0.0.0", PORT), Passerelle).serve_forever()
    except KeyboardInterrupt:
        sys.exit(0)
