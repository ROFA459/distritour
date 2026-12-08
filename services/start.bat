@echo off
cd /d %~dp0
python -m pip install -q -r requirements.txt
python auth_service\manage.py migrate
python client_service\manage.py migrate
python livreur_service\manage.py migrate
start "auth 8000" cmd /k python auth_service\manage.py runserver 0.0.0.0:8000
start "client 8001" cmd /k python client_service\manage.py runserver 0.0.0.0:8001
start "livreur 8002" cmd /k python livreur_service\manage.py runserver 0.0.0.0:8002
start "worker" cmd /k python client_service\manage.py worker
