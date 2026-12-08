FROM python:3.13-slim
ARG SERVICE
ENV SERVICE=$SERVICE
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt gunicorn "psycopg[binary]"
COPY ${SERVICE}/ .
COPY register.py .
CMD ["sh", "-c", "python manage.py migrate && python register.py && exec gunicorn $SERVICE.wsgi -b 0.0.0.0:8000 -w 2"]
