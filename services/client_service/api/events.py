import json
import logging
import os

import pika

RABBIT_URL = os.getenv("RABBITMQ_URL", "amqp://guest:guest@127.0.0.1:5672/")
QUEUE = "notifications"


def publier(user_id, message):
    """Send a message to RabbitMQ. The order still works if RabbitMQ is down."""
    if not RABBIT_URL:  # RABBITMQ_URL="" (tests, CI): write straight away
        from .models import Notification
        Notification.objects.create(user_id=user_id, message=message[:200])
        return
    try:
        connexion = pika.BlockingConnection(pika.URLParameters(RABBIT_URL))
        canal = connexion.channel()
        canal.queue_declare(queue=QUEUE, durable=True)
        canal.basic_publish(
            exchange="", routing_key=QUEUE,
            body=json.dumps({"user_id": user_id, "message": message}),
            properties=pika.BasicProperties(delivery_mode=2),  # survives a restart
        )
        connexion.close()
    except (pika.exceptions.AMQPError, OSError):
        # No broker (local run without Docker): write the notification ourselves
        # instead of losing it. The worker stays the normal path.
        logging.warning("RabbitMQ indisponible, notification écrite directement")
        from .models import Notification
        Notification.objects.create(user_id=user_id, message=message[:200])
