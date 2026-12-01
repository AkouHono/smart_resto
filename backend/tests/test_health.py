from sqlalchemy.exc import IntegrityError

from app.database.database import SessionLocal, get_db
from app.main import app


def test_health_endpoints(client):
    assert client.get("/health").json() == {"status": "healthy"}
    assert client.get("/health/db").json() == {"status": "healthy", "database": "reachable"}


def test_health_db_returns_503_when_database_is_down(client):
    class BrokenSession:
        def execute(self, *args, **kwargs):
            raise RuntimeError("connection refused")

    app.dependency_overrides[get_db] = lambda: BrokenSession()
    try:
        r = client.get("/health/db")
    finally:
        app.dependency_overrides.clear()
    assert r.status_code == 503


def test_integrity_error_becomes_409(client):
    """Race condition: the duplicate check passed, but the DB constraint fires on commit."""

    def session_with_failing_commit():
        db = SessionLocal()

        def failing_commit():
            raise IntegrityError("INSERT", {}, Exception("duplicate key"))

        db.commit = failing_commit
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = session_with_failing_commit
    try:
        r = client.post("/tables/", json={"table_number": 12, "capacity": 2})
    finally:
        app.dependency_overrides.clear()
    assert r.status_code == 409
    assert "conflicts" in r.json()["detail"]
