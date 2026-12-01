"""Send order events to n8n through a webhook.

Reliability rule from the spec: a failed notification must NEVER cancel or hide an
order that is already saved. This module is only called after the database commit,
from a background task, and it never raises.
"""
import logging
from typing import Any

import httpx

from app import core_config

logger = logging.getLogger(__name__)

EVENT_ORDER_CREATED = "order.created"
EVENT_ORDER_STATUS_CHANGED = "order.status_changed"


def build_payload(event: str, order: Any) -> dict:
    """Build a JSON-safe payload from an OrderResponse."""
    return {
        "event": event,
        "order_id": order.id,
        "status": order.status.value,
        "total_amount": str(order.total_amount),
        "created_at": order.created_at.isoformat(),
        "updated_at": order.updated_at.isoformat(),
        "customer": {
            "name": order.customer.name,
            "phone": order.customer.phone,
            "email": order.customer.email,
        },
        "table_number": order.table_number,
        "items": [
            {
                "product_name": item.product_name,
                "quantity": item.quantity,
                "unit_price": str(item.unit_price),
                "subtotal": str(item.subtotal),
            }
            for item in order.items
        ],
    }


def send_order_event(event: str, order: Any) -> bool:
    """POST the event to n8n. Returns True on success; never raises."""
    url = core_config.N8N_WEBHOOK_URL
    if not url:
        logger.debug("N8N_WEBHOOK_URL not set, skipping %s for order %s", event, order.id)
        return False

    headers = {}
    if core_config.N8N_WEBHOOK_SECRET:
        headers["X-Webhook-Secret"] = core_config.N8N_WEBHOOK_SECRET

    try:
        payload = build_payload(event, order)
        response = httpx.post(
            url,
            json=payload,
            headers=headers,
            timeout=core_config.WEBHOOK_TIMEOUT_SECONDS,
        )
        response.raise_for_status()
    except Exception as exc:  # noqa: BLE001 - a notification must never break the API
        logger.warning("Webhook %s for order %s failed: %s", event, order.id, exc)
        return False

    logger.info("Webhook %s sent for order %s", event, order.id)
    return True
