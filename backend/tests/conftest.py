import os
import tempfile

# Must be set before the app is imported: tests run on an in-memory SQLite database.
os.environ["DATABASE_URL"] = "sqlite://"
# Never call a real n8n instance from the tests (overrides the .env value).
os.environ["N8N_WEBHOOK_URL"] = ""
# Tests build the schema with create_all; migrations are tested separately.
os.environ["RUN_MIGRATIONS"] = "false"
# Routes are open by default in tests; test_menu_admin.py enables the staff code.
os.environ["ADMIN_API_KEY"] = ""
# Uploaded pictures go to a throwaway folder
os.environ["MEDIA_DIR"] = tempfile.mkdtemp(prefix="resto-media-")

import pytest
from fastapi.testclient import TestClient

from app.database.database import Base, engine
from app.main import app


@pytest.fixture()
def client():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture()
def menu(client):
    """A small menu: 1 category, 2 available products, 1 unavailable, 1 table."""
    cat = client.post("/categories/", json={"name": "Plats"}).json()
    burger = client.post(
        "/products/", json={"name": "Burger", "price": "8.50", "category_id": cat["id"]}
    ).json()
    fries = client.post(
        "/products/", json={"name": "Frites", "price": "3.20", "category_id": cat["id"]}
    ).json()
    soup = client.post(
        "/products/",
        json={"name": "Soupe", "price": "5.00", "category_id": cat["id"], "is_available": False},
    ).json()
    table = client.post("/tables/", json={"table_number": 4, "capacity": 4}).json()
    return {"category": cat, "burger": burger, "fries": fries, "soup": soup, "table": table}
