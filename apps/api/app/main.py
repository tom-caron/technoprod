import json
import logging
import os
from datetime import datetime, timezone
from typing import Optional

from azure.servicebus import ServiceBusMessage
from azure.servicebus.aio import ServiceBusClient
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
import redis.asyncio as redis

logger = logging.getLogger("techshop-api")
logging.basicConfig(level=logging.INFO)

ENV = os.getenv("ENV", "development")
REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", "6379"))
SERVICE_BUS_CONNECTION_STRING = os.getenv("SERVICE_BUS_CONNECTION_STRING")
SERVICE_BUS_QUEUE_NAME = os.getenv("SERVICE_BUS_QUEUE_NAME", "commandes")

app = FastAPI(
    title="TechShop API",
    version="1.0.0",
    description="API FastAPI pour le mini-projet cloud-native TechShop.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

redis_client: Optional[redis.Redis] = None


class CommandeCreate(BaseModel):
    client_id: str = Field(..., min_length=1, examples=["C-001"])
    montant: float = Field(..., gt=0, examples=[129.90])


class CommandeResponse(BaseModel):
    status: str
    queue: str
    message: dict


@app.on_event("startup")
async def startup_event() -> None:
    global redis_client
    redis_client = redis.Redis(host=REDIS_HOST, port=REDIS_PORT, decode_responses=True)
    try:
        await redis_client.ping()
        logger.info("Redis reachable on %s:%s", REDIS_HOST, REDIS_PORT)
    except Exception as exc:
        logger.warning("Redis unavailable during startup: %s", exc)


@app.on_event("shutdown")
async def shutdown_event() -> None:
    if redis_client:
        await redis_client.close()


@app.get("/health")
@app.get("/api/health")
async def health() -> dict:
    redis_status = "unknown"
    if redis_client:
        try:
            await redis_client.ping()
            redis_status = "ok"
        except Exception:
            redis_status = "unavailable"
    return {"status": "ok", "env": ENV, "redis": redis_status}


@app.get("/")
async def root() -> dict:
    return {"service": "techshop-api", "version": "1.0.0"}


@app.post("/commandes", response_model=CommandeResponse)
@app.post("/api/commandes", response_model=CommandeResponse)
async def create_commande(payload: CommandeCreate) -> CommandeResponse:
    if not SERVICE_BUS_CONNECTION_STRING:
        raise HTTPException(
            status_code=500,
            detail="SERVICE_BUS_CONNECTION_STRING is not configured",
        )

    message = {
        "client_id": payload.client_id,
        "montant": round(payload.montant, 2),
        "statut": "traite",
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }

    try:
        async with ServiceBusClient.from_connection_string(
            conn_str=SERVICE_BUS_CONNECTION_STRING,
            logging_enable=True,
        ) as client:
            sender = client.get_queue_sender(queue_name=SERVICE_BUS_QUEUE_NAME)
            async with sender:
                await sender.send_messages(ServiceBusMessage(json.dumps(message)))
    except Exception as exc:
        logger.exception("Unable to publish order message to Service Bus")
        raise HTTPException(status_code=502, detail="Service Bus publish failed") from exc

    if redis_client:
        try:
            await redis_client.incr("orders:created")
        except Exception as exc:
            logger.warning("Redis metric increment failed: %s", exc)

    return CommandeResponse(status="queued", queue=SERVICE_BUS_QUEUE_NAME, message=message)
