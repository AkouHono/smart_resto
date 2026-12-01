import httpx
import pytest

from app import core_config
from app.services import notification_service

CUSTOMER = {"name": "Kofi", "phone": "0700000002", "email": "kofi@example.com"}


@pytest.fixture()
def webhook_enabled(monkeypatch):
    monkeypatch.setattr(core_config, "N8N_WEBHOOK_URL", "http://n8n.test/webhook/new-order")
    monkeypatch.setattr(core_config, "N8N_WEBHOOK_SECRET", "s3cret")


@pytest.fixture()
def calls(monkeypatch):
    """Replace httpx.post by a fake that records calls."""
    recorded = []

    def fake_post(url, json=None, headers=None, timeout=None):
        recorded.append({"url": url, "json": json, "headers": headers, "timeout": timeout})
        return httpx.Response(200, request=httpx.Request("POST", url))

    monkeypatch.setattr(notification_service.httpx, "post", fake_post)
    return recorded


def place_order(client, menu):
    return client.post(
        "/orders/",
        json={
            "customer": CUSTOMER,
            "table_id": menu["table"]["id"],
            "items": [{"product_id": menu["burger"]["id"], "quantity": 2}],
        },
    )


def test_order_created_triggers_webhook(client, menu, webhook_enabled, calls):
    r = place_order(client, menu)
    assert r.status_code == 201

    assert len(calls) == 1
    call = calls[0]
    assert call["url"] == "http://n8n.test/webhook/new-order"
    assert call["headers"] == {"X-Webhook-Secret": "s3cret"}
    body = call["json"]
    assert body["event"] == "order.created"
    assert body["order_id"] == r.json()["id"]
    assert body["status"] == "pending"
    assert body["total_amount"] == "17.00"
    assert body["table_number"] == 4
    assert body["customer"]["email"] == "kofi@example.com"
    assert body["items"] == [
        {"product_name": "Burger", "quantity": 2, "unit_price": "8.50", "subtotal": "17.00"}
    ]


def test_status_change_triggers_webhook_only_when_changed(client, menu, webhook_enabled, calls):
    oid = place_order(client, menu).json()["id"]
    calls.clear()

    client.patch(f"/orders/{oid}/status", json={"status": "preparing"})
    assert [c["json"]["event"] for c in calls] == ["order.status_changed"]
    assert calls[0]["json"]["status"] == "preparing"

    # Same status again: no new event
    client.patch(f"/orders/{oid}/status", json={"status": "preparing"})
    assert len(calls) == 1

    # Refused transition: no event
    client.patch(f"/orders/{oid}/status", json={"status": "pending"})
    assert len(calls) == 1


@pytest.mark.parametrize(
    "error",
    [httpx.ConnectError("n8n down"), httpx.ReadTimeout("too slow"), RuntimeError("boom")],
)
def test_failed_webhook_never_cancels_the_order(client, menu, webhook_enabled, monkeypatch, error):
    def failing_post(*args, **kwargs):
        raise error

    monkeypatch.setattr(notification_service.httpx, "post", failing_post)

    r = place_order(client, menu)
    assert r.status_code == 201
    oid = r.json()["id"]
    assert client.get(f"/orders/{oid}").status_code == 200
    assert client.patch(f"/orders/{oid}/status", json={"status": "preparing"}).status_code == 200


def test_http_error_from_n8n_is_swallowed(client, menu, webhook_enabled, monkeypatch):
    def error_post(url, **kwargs):
        return httpx.Response(500, request=httpx.Request("POST", url))

    monkeypatch.setattr(notification_service.httpx, "post", error_post)
    assert place_order(client, menu).status_code == 201


def test_no_call_when_url_is_empty(client, menu, monkeypatch, calls):
    monkeypatch.setattr(core_config, "N8N_WEBHOOK_URL", "")
    assert place_order(client, menu).status_code == 201
    assert calls == []
