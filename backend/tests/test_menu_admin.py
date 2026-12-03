import pytest

from app import core_config

KEY = {"X-Admin-Key": "code-gerant-123"}


@pytest.fixture()
def protected(monkeypatch):
    monkeypatch.setattr(core_config, "ADMIN_API_KEY", "code-gerant-123")


# ---------- Menu content ----------

def test_menu_order_uses_position_then_name(client):
    drinks = client.post("/categories/", json={"name": "Boissons", "position": 30}).json()
    starters = client.post(
        "/categories/", json={"name": "Entrées", "position": 10, "description": "Pour commencer"}
    ).json()
    client.post("/categories/", json={"name": "Plats", "position": 20})

    names = [c["name"] for c in client.get("/categories/").json()]
    assert names == ["Entrées", "Plats", "Boissons"]
    assert starters["description"] == "Pour commencer"

    for name, pos in [("Soda", 2), ("Bissap", 1), ("Eau", 1)]:
        client.post(
            "/products/",
            json={"name": name, "price": "500", "category_id": drinks["id"], "position": pos},
        )
    products = client.get(f"/products/?category_id={drinks['id']}").json()
    assert [p["name"] for p in products] == ["Bissap", "Eau", "Soda"]


def test_product_details_image_and_validation(client, menu):
    pid = menu["burger"]["id"]
    r = client.patch(
        f"/products/{pid}",
        json={"description": "Bœuf, cheddar", "image_url": "https://img.example.com/burger.jpg"},
    )
    assert r.status_code == 200
    assert r.json()["image_url"] == "https://img.example.com/burger.jpg"

    # Remove the picture
    assert client.patch(f"/products/{pid}", json={"image_url": None}).json()["image_url"] is None

    assert client.patch(f"/products/{pid}", json={"image_url": "pas une url"}).status_code == 422
    assert client.patch(f"/products/{pid}", json={"price": "-5"}).status_code == 422
    assert client.patch(f"/products/{pid}", json={"name": None}).status_code == 422


def test_update_category(client, menu):
    cid = menu["category"]["id"]
    r = client.patch(f"/categories/{cid}", json={"description": "Nos plats", "position": 5})
    assert r.status_code == 200
    assert r.json() == {"id": cid, "name": "Plats", "description": "Nos plats", "position": 5}
    client.post("/categories/", json={"name": "Desserts"})
    assert client.patch(f"/categories/{cid}", json={"name": "Desserts"}).status_code == 409


# ---------- Deletion rules ----------

def test_delete_product_never_ordered(client, menu):
    pid = menu["soup"]["id"]
    assert client.delete(f"/products/{pid}").status_code == 204
    assert client.get(f"/products/{pid}").status_code == 404


def test_cannot_delete_product_already_ordered(client, menu):
    pid = menu["burger"]["id"]
    client.post(
        "/orders/",
        json={
            "customer": {"name": "Awa", "phone": "0700000001"},
            "items": [{"product_id": pid, "quantity": 1}],
        },
    )
    r = client.delete(f"/products/{pid}")
    assert r.status_code == 409
    assert "indisponible" in r.json()["detail"]


def test_delete_category_only_when_empty(client, menu):
    cid = menu["category"]["id"]
    assert client.delete(f"/categories/{cid}").status_code == 409
    empty = client.post("/categories/", json={"name": "Vide"}).json()
    assert client.delete(f"/categories/{empty['id']}").status_code == 204


# ---------- Staff code ----------

def test_menu_changes_require_staff_code(client, menu, protected):
    cid = menu["category"]["id"]
    pid = menu["burger"]["id"]
    new_product = {"name": "Jus", "price": "800", "category_id": cid}

    # Without code: refused
    assert client.post("/products/", json=new_product).status_code == 401
    assert client.patch(f"/products/{pid}", json={"price": "1"}).status_code == 401
    assert client.delete(f"/products/{pid}").status_code == 401
    assert client.post("/categories/", json={"name": "X"}).status_code == 401
    assert client.post("/tables/", json={"table_number": 9, "capacity": 2}).status_code == 401
    wrong = {"X-Admin-Key": "mauvais"}
    assert client.post("/products/", json=new_product, headers=wrong).status_code == 401

    # With code: accepted
    assert client.post("/products/", json=new_product, headers=KEY).status_code == 201
    assert client.patch(f"/products/{pid}", json={"price": "9"}, headers=KEY).status_code == 200


def test_staff_data_requires_code_but_client_journey_stays_open(client, menu, protected):
    # Client journey: menu + ordering, no code
    assert client.get("/categories/").status_code == 200
    assert client.get("/products/").status_code == 200
    assert client.get("/tables/").status_code == 200
    r = client.post(
        "/orders/",
        json={
            "customer": {"name": "Awa", "phone": "0700000001"},
            "items": [{"product_id": menu["burger"]["id"], "quantity": 1}],
        },
    )
    assert r.status_code == 201
    oid = r.json()["id"]

    # Staff data: personal data and orders
    for url in ("/orders/", f"/orders/{oid}", "/customers/"):
        assert client.get(url).status_code == 401
        assert client.get(url, headers=KEY).status_code == 200
    assert client.patch(f"/orders/{oid}/status", json={"status": "preparing"}).status_code == 401


def test_auth_check(client, protected):
    assert client.get("/auth/check").status_code == 401
    assert client.get("/auth/check", headers=KEY).json() == {"status": "ok", "protected": True}


def test_cors_allows_any_localhost_port(client):
    def preflight(origin):
        return client.options(
            "/products/",
            headers={"Origin": origin, "Access-Control-Request-Method": "GET"},
        ).headers.get("access-control-allow-origin")

    assert preflight("http://localhost:61421") == "http://localhost:61421"
    assert preflight("http://127.0.0.1:4200") == "http://127.0.0.1:4200"
    assert preflight("https://evil.example.com") is None
