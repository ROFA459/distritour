"""Fresh SQLite databases for the local run (no Docker): python reset_dev_db.py

test_api.py replays a whole scenario and asserts on distances, so it needs
databases without the requests left by a previous run. Stop the three
runserver windows before using this.
"""
import pathlib
import subprocess
import sys

RACINE = pathlib.Path(__file__).resolve().parent

for service in ("auth_service", "client_service", "livreur_service"):
    base = RACINE / service / "db.sqlite3"
    if base.exists():
        base.unlink()
        print(f"- {service}/db.sqlite3 supprimée")
    subprocess.run([sys.executable, str(RACINE / service / "manage.py"), "migrate", "-v", "0"], check=True)
    print(f"+ {service} migrée")
print("Bases prêtes.")
