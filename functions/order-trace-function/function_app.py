import json
import logging
import os
import uuid
from datetime import datetime, timezone

import azure.functions as func
import pyodbc

app = func.FunctionApp()
SQL_CONNECTION_STRING = os.getenv("SQL_CONNECTION_STRING")


def _parse_datetime(value: str) -> datetime:
    if not value:
        return datetime.now(timezone.utc)
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return datetime.now(timezone.utc)


@app.function_name(name="CommandesServiceBusTrigger")
@app.service_bus_queue_trigger(
    arg_name="msg",
    queue_name="commandes",
    connection="ServiceBusConnection",
)
def commandes_service_bus_trigger(msg: func.ServiceBusMessage) -> None:
    raw_body = msg.get_body().decode("utf-8")
    logging.info("Commande message received: %s", raw_body)

    if not SQL_CONNECTION_STRING:
        raise RuntimeError("SQL_CONNECTION_STRING is not configured")

    try:
        payload = json.loads(raw_body)
        client_id = str(payload["client_id"])
        montant = float(payload["montant"])
        statut = str(payload.get("statut", "traite"))
        date_creation = _parse_datetime(payload.get("timestamp"))
    except (KeyError, TypeError, ValueError, json.JSONDecodeError) as exc:
        logging.exception("Invalid Service Bus message payload")
        raise exc

    commande_id = str(uuid.uuid4())
    insert_query = """
        INSERT INTO dbo.commandes (id, client_id, montant, statut, date_creation)
        VALUES (?, ?, ?, ?, ?)
    """

    with pyodbc.connect(SQL_CONNECTION_STRING) as connection:
        with connection.cursor() as cursor:
            cursor.execute(insert_query, commande_id, client_id, montant, statut, date_creation)
        connection.commit()

    logging.info("Commande %s inserted for client %s. Simulated email sent.", commande_id, client_id)
