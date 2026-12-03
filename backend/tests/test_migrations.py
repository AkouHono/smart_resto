from alembic import command
from sqlalchemy import inspect, text

from app.database.database import Base, engine
from app.database.migrations import alembic_config, run_migrations


def _reset_database():
    Base.metadata.drop_all(bind=engine)
    with engine.begin() as conn:
        conn.execute(text("DROP TABLE IF EXISTS alembic_version"))


def _columns(table):
    return {c["name"] for c in inspect(engine).get_columns(table)}


def test_migrations_build_the_same_schema_as_the_models():
    _reset_database()
    try:
        run_migrations()
        tables = set(inspect(engine).get_table_names())
        assert set(Base.metadata.tables) <= tables
        for name, table in Base.metadata.tables.items():
            assert _columns(name) == {c.name for c in table.columns}, name
    finally:
        _reset_database()


def test_existing_database_is_upgraded_and_data_is_kept():
    """A database created before Alembic (old schema, no alembic_version) keeps its data."""
    _reset_database()
    try:
        config = alembic_config()
        with engine.begin() as conn:
            config.attributes["connection"] = conn
            command.upgrade(config, "0001")
            conn.execute(text("DROP TABLE alembic_version"))
            conn.execute(text("INSERT INTO categories (id, name) VALUES (1, 'Plats')"))
            conn.execute(
                text(
                    "INSERT INTO products (id, name, price, category_id, is_available) "
                    "VALUES (1, 'Garba', 2000, 1, 1)"
                )
            )
        assert "image_url" not in _columns("products")

        run_migrations()

        assert {"image_url", "position"} <= _columns("products")
        assert {"description", "position"} <= _columns("categories")
        with engine.connect() as conn:
            row = conn.execute(text("SELECT name, position, image_url FROM products")).one()
        assert tuple(row) == ("Garba", 0, None)

        run_migrations()  # running again changes nothing
    finally:
        _reset_database()
