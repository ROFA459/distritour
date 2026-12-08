# DistriTour backend

## Installation

```powershell
python -m pip install -r requirements.txt
Copy-Item .env.example .env
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver 127.0.0.1:8001
```

## PostgreSQL avec Docker

```powershell
docker compose up -d db
```

Puis renseigner `USE_SQLITE=False` dans `.env`.

## API

- `/api/accounts/register/`
- `/api/accounts/login/`
- `/api/accounts/refresh/`
- `/api/accounts/me/`
- `/api/logistics/shipments/`
- `/api/logistics/shipments/track/<numero>/`
- `/api/logistics/tours/`
- `/api/schema/`
- `/api/docs/`
