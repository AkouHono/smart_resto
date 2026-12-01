from decimal import Decimal

CUSTOMER = {"name": "Awa", "phone": "0700000001", "email": "awa@example.com"}


def order_payload(menu, items, table=True, **extra):
    payload = {"customer": CUSTOMER, "items": items, **extra}
    if table:
        payload["table_id"] = menu["table"]["id"]
    return payload


# ---------- Catalogue ----------

def test_menu_listing_and_filters(client, menu):
    assert len(client.get("/categories/").json()) == 1
    assert len(client.get("/products/").json()) == 3
    available = client.get("/products/?available_only=true").json()
    assert {p["name"] for p in available} == {"Burger", "Frites"}


def test_admin_updates_price_and_availability(client, menu):
    pid = menu["soup"]["id"]
    r = client.patch(f"/products/{pid}", json={"price": "6.00", "is_available": True})
    assert r.status_code == 200
    assert Decimal(r.json()["price"]) == Decimal("6.00")
    assert r.json()["is_available"] is True


def test_duplicate_table_and_category_rejected(client, menu):
    assert client.post("/tables/", json={"table_number": 4, "capacity": 2}).status_code == 409
    assert client.post("/categories/", json={"name": "Plats"}).status_code == 409


# ---------- Orders ----------

def test_create_order_computes_total_server_side(client, menu):
    items = [
        {"product_id": menu["burger"]["id"], "quantity": 2},
        {"product_id": menu["fries"]["id"], "quantity": 1},
        {"product_id": menu["burger"]["id"], "quantity": 1},  # merged with first line
    ]
    # A price sent by the browser is ignored (extra field)
    r = client.post("/orders/", json=order_payload(menu, items, total_amount="0.01"))
    assert r.status_code == 201, r.text
    order = r.json()

    assert order["status"] == "pending"
    assert order["table_number"] == 4
    assert Decimal(order["total_amount"]) == Decimal("28.70")  # 3*8.50 + 3.20
    lines = {i["product_name"]: i for i in order["items"]}
    assert lines["Burger"]["quantity"] == 3
    assert Decimal(lines["Burger"]["subtotal"]) == Decimal("25.50")


def test_order_without_table_is_allowed(client, menu):
    items = [{"product_id": menu["fries"]["id"], "quantity": 1}]
    r = client.post("/orders/", json=order_payload(menu, items, table=False))
    assert r.status_code == 201
    assert r.json()["table_id"] is None


def test_unavailable_or_unknown_product_rejected_and_nothing_saved(client, menu):
    bad = [
        {"product_id": menu["burger"]["id"], "quantity": 1},
        {"product_id": menu["soup"]["id"], "quantity": 1},
    ]
    assert client.post("/orders/", json=order_payload(menu, bad)).status_code == 409

    unknown = [{"product_id": 999, "quantity": 1}]
    assert client.post("/orders/", json=order_payload(menu, unknown)).status_code == 404

    assert client.get("/orders/").json() == []
    assert client.get("/customers/").json() == []


def test_invalid_input_rejected(client, menu):
    assert client.post("/orders/", json=order_payload(menu, [])).status_code == 422
    zero = [{"product_id": menu["burger"]["id"], "quantity": 0}]
    assert client.post("/orders/", json=order_payload(menu, zero)).status_code == 422
    missing_table = order_payload(menu, [{"product_id": menu["burger"]["id"], "quantity": 1}])
    missing_table["table_id"] = 999
    assert client.post("/orders/", json=missing_table).status_code == 404


def test_returning_customer_is_reused(client, menu):
    items = [{"product_id": menu["fries"]["id"], "quantity": 1}]
    client.post("/orders/", json=order_payload(menu, items))
    client.post("/orders/", json=order_payload(menu, items))
    assert len(client.get("/customers/").json()) == 1
    assert len(client.get("/orders/").json()) == 2


def test_price_history_is_preserved(client, menu):
    items = [{"product_id": menu["burger"]["id"], "quantity": 1}]
    order_id = client.post("/orders/", json=order_payload(menu, items)).json()["id"]
    client.patch(f"/products/{menu['burger']['id']}", json={"price": "99.00"})
    order = client.get(f"/orders/{order_id}").json()
    assert Decimal(order["items"][0]["unit_price"]) == Decimal("8.50")
    assert Decimal(order["total_amount"]) == Decimal("8.50")


def test_status_workflow(client, menu):
    items = [{"product_id": menu["burger"]["id"], "quantity": 1}]
    oid = client.post("/orders/", json=order_payload(menu, items)).json()["id"]

    # Cannot skip steps
    assert client.patch(f"/orders/{oid}/status", json={"status": "ready"}).status_code == 409

    for step in ("preparing", "ready", "completed"):
        r = client.patch(f"/orders/{oid}/status", json={"status": step})
        assert r.status_code == 200 and r.json()["status"] == step

    assert client.patch(f"/orders/{oid}/status", json={"status": "pending"}).status_code == 409
    assert client.patch(f"/orders/{oid}/status", json={"status": "foo"}).status_code == 422

    assert len(client.get("/orders/?status=completed").json()) == 1
    assert client.get("/orders/?status=pending").json() == []
    assert client.get("/orders/12345").status_code == 404
