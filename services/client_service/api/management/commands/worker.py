import json
import time

import pika
from django.core.management.base import BaseCommand

from api.events import QUEUE, RABBIT_URL
from api.models import Notification


def traiter(canal, methode, proprietes, corps):
    data = json.loads(corps)
    Notification.objects.create(user_id=data["user_id"], message=data["message"])
    canal.basic_ack(methode.delivery_tag)  # remove from the queue once saved
    print("Notification:", data)


class Command(BaseCommand):
    help = "Consume the RabbitMQ notifications queue"

    def handle(self, *args, **options):
        while True:
            try:
                canal = pika.BlockingConnection(pika.URLParameters(RABBIT_URL)).channel()
                canal.queue_declare(queue=QUEUE, durable=True)
                canal.basic_consume(queue=QUEUE, on_message_callback=traiter)
                print("Worker ready", flush=True)
                canal.start_consuming()
            except pika.exceptions.AMQPError:
                print("RabbitMQ indisponible, retry in 5s", flush=True)
                time.sleep(5)
