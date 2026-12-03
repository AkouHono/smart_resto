"""Fill the database with demo data (menu + tables).

Usage, from the backend/ folder:
    venv\\Scripts\\python seed.py           # create or update the demo data (no duplicates)
    venv\\Scripts\\python seed.py --reset   # DELETE all orders, customers, menu and tables first
"""
import argparse
from decimal import Decimal

import app.models  # noqa: F401  (registers every model)
from app.database.database import Base, SessionLocal, engine
from app.models import Category, Customer, Order, OrderItem, Product, RestaurantTable

# Prices in FCFA
MENU: dict[str, list[tuple[str, str, int, bool]]] = {
    "Entrées": [
        ("Salade avocat-crevettes", "Avocat, crevettes sautées, vinaigrette citron.", 3500, True),
        ("Alloco sauce piment", "Bananes plantains frites, sauce piment maison.", 1500, True),
        ("Nems au poulet", "4 nems croustillants, sauce aigre-douce.", 2500, True),
        ("Soupe du jour", "Selon le marché, servie avec du pain.", 2000, False),
    ],
    "Plats": [
        ("Garba", "Attiéké, thon frit, piment et oignons.", 2000, True),
        ("Poulet braisé", "Demi-poulet mariné, attiéké ou frites.", 5000, True),
        ("Poisson braisé", "Tilapia braisé, attiéké et sauce tomate.", 6000, True),
        ("Kedjenou de poulet", "Poulet mijoté aux légumes, riz blanc.", 5500, True),
        ("Burger maison", "Bœuf, cheddar, oignons caramélisés, frites.", 4500, True),
    ],
    "Boissons": [
        ("Bissap", "Jus d'hibiscus maison, 50 cl.", 1000, True),
        ("Gnamakoudji", "Jus de gingembre maison, 50 cl.", 1000, True),
        ("Eau minérale", "Bouteille 1,5 L.", 700, True),
        ("Soda", "Canette 33 cl, selon disponibilité.", 800, True),
    ],
    "Desserts": [
        ("Dêguê", "Mil au lait caillé sucré.", 1500, True),
        ("Salade de fruits", "Fruits frais de saison.", 2000, True),
    ],
}

CATEGORY_DESCRIPTIONS = {
    "Entrées": "Pour bien commencer le repas.",
    "Plats": "Nos spécialités, préparées à la commande.",
    "Boissons": "Jus maison et boissons fraîches.",
    "Desserts": "Une touche sucrée pour finir.",
}

# (table_number, capacity)
TABLES = [(1, 2), (2, 2), (3, 4), (4, 4), (5, 4), (6, 6), (7, 6), (8, 4)]


def reset(db) -> None:
    for model in (OrderItem, Order, Customer, Product, Category, RestaurantTable):
        db.query(model).delete()
    db.commit()
    print("Base vidée.")


def seed(db) -> None:
    created = updated = 0

    for category_index, (category_name, products) in enumerate(MENU.items()):
        category = db.query(Category).filter_by(name=category_name).first()
        if not category:
            category = Category(name=category_name)
            db.add(category)
            created += 1
        category.description = CATEGORY_DESCRIPTIONS.get(category_name)
        category.position = (category_index + 1) * 10  # gaps leave room to insert later
        db.flush()

        for product_index, (name, description, price, available) in enumerate(products):
            product = db.query(Product).filter_by(name=name).first()
            values = {
                "description": description,
                "price": Decimal(price),
                "category_id": category.id,
                "is_available": available,
                "position": (product_index + 1) * 10,
            }
            if product:
                for field, value in values.items():
                    setattr(product, field, value)
                updated += 1
            else:
                db.add(Product(name=name, **values))
                created += 1

    for number, capacity in TABLES:
        table = db.query(RestaurantTable).filter_by(table_number=number).first()
        if table:
            table.capacity = capacity
            updated += 1
        else:
            db.add(RestaurantTable(table_number=number, capacity=capacity))
            created += 1

    db.commit()
    print(
        f"OK : {created} éléments créés, {updated} mis à jour "
        f"({len(MENU)} catégories, {sum(len(p) for p in MENU.values())} produits, "
        f"{len(TABLES)} tables)."
    )


def main() -> None:
    parser = argparse.ArgumentParser(description="Données de démo Smart Restaurant")
    parser.add_argument(
        "--reset",
        action="store_true",
        help="supprime commandes, clients, menu et tables avant de remplir",
    )
    args = parser.parse_args()

    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        if args.reset:
            reset(db)
        seed(db)


if __name__ == "__main__":
    main()
