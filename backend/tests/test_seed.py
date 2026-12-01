import seed
from app.database.database import SessionLocal
from app.models import Category, Product, RestaurantTable


def test_seed_is_idempotent(client):
    with SessionLocal() as db:
        seed.seed(db)
        seed.seed(db)  # second run must not create duplicates
        assert db.query(Category).count() == len(seed.MENU)
        assert db.query(Product).count() == sum(len(p) for p in seed.MENU.values())
        assert db.query(RestaurantTable).count() == len(seed.TABLES)
        assert db.query(Product).filter_by(is_available=False).count() >= 1


def test_seeded_menu_can_be_ordered(client):
    with SessionLocal() as db:
        seed.seed(db)
    garba = next(p for p in client.get("/products/").json() if p["name"] == "Garba")
    r = client.post(
        "/orders/",
        json={
            "customer": {"name": "Ama", "phone": "0700000003"},
            "items": [{"product_id": garba["id"], "quantity": 3}],
        },
    )
    assert r.status_code == 201
    assert r.json()["total_amount"] == "6000.00"
