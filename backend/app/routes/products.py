from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy.orm import Session

from app.database.database import get_db
from app.models.category import Category
from app.models.order_item import OrderItem
from app.models.product import Product
from app.schemas.product import ProductCreate, ProductResponse, ProductUpdate
from app.security import require_staff
from app.services import media_service

router = APIRouter(prefix="/products", tags=["Products"])
staff_only = [Depends(require_staff)]

NON_NULLABLE_FIELDS = ("name", "price", "category_id", "is_available", "position")


def _ensure_category_exists(db: Session, category_id: int) -> None:
    if not db.get(Category, category_id):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Category not found")


def _get_or_404(db: Session, product_id: int) -> Product:
    product = db.get(Product, product_id)
    if not product:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Product not found")
    return product


@router.post(
    "/",
    response_model=ProductResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=staff_only,
)
def create_product(product: ProductCreate, db: Session = Depends(get_db)):
    _ensure_category_exists(db, product.category_id)
    new_product = Product(**product.model_dump())
    db.add(new_product)
    db.commit()
    db.refresh(new_product)
    return new_product


@router.get("/", response_model=list[ProductResponse])
def get_products(
    category_id: int | None = None,
    available_only: bool = False,
    db: Session = Depends(get_db),
):
    """Menu order: position, then name."""
    query = db.query(Product)
    if category_id is not None:
        query = query.filter(Product.category_id == category_id)
    if available_only:
        query = query.filter(Product.is_available.is_(True))
    return query.order_by(Product.position, Product.name).all()


@router.get("/{product_id}", response_model=ProductResponse)
def get_product(product_id: int, db: Session = Depends(get_db)):
    return _get_or_404(db, product_id)


@router.patch("/{product_id}", response_model=ProductResponse, dependencies=staff_only)
def update_product(product_id: int, payload: ProductUpdate, db: Session = Depends(get_db)):
    """Manager: update price, availability, name, description, picture, category or order."""
    product = _get_or_404(db, product_id)

    changes = payload.model_dump(exclude_unset=True)
    for field in NON_NULLABLE_FIELDS:
        if field in changes and changes[field] is None:
            raise HTTPException(422, f"Field {field} cannot be null")
    if "category_id" in changes:
        _ensure_category_exists(db, changes["category_id"])

    old_image = product.image_url
    for field, value in changes.items():
        setattr(product, field, value)
    db.commit()
    db.refresh(product)
    if old_image != product.image_url:
        media_service.delete_local_image(old_image)
    return product


@router.post("/{product_id}/image", response_model=ProductResponse, dependencies=staff_only)
async def upload_product_image(
    product_id: int,
    file: UploadFile = File(description="Photo JPEG, PNG ou WebP"),
    db: Session = Depends(get_db),
):
    """Manager: upload the product picture (replaces the previous one)."""
    product = _get_or_404(db, product_id)
    new_url = await media_service.save_product_image(file)
    old_image = product.image_url
    product.image_url = new_url
    try:
        db.commit()
    except Exception:
        db.rollback()
        media_service.delete_local_image(new_url)
        raise
    db.refresh(product)
    media_service.delete_local_image(old_image)
    return product


@router.delete("/{product_id}/image", response_model=ProductResponse, dependencies=staff_only)
def delete_product_image(product_id: int, db: Session = Depends(get_db)):
    product = _get_or_404(db, product_id)
    old_image = product.image_url
    product.image_url = None
    db.commit()
    db.refresh(product)
    media_service.delete_local_image(old_image)
    return product


@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT, dependencies=staff_only)
def delete_product(product_id: int, db: Session = Depends(get_db)):
    """A product already ordered is kept for history: mark it unavailable instead."""
    product = _get_or_404(db, product_id)
    if db.query(OrderItem).filter(OrderItem.product_id == product_id).first():
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            "Ce produit figure dans des commandes passées : rendez-le indisponible au lieu de le supprimer.",
        )
    image = product.image_url
    db.delete(product)
    db.commit()
    media_service.delete_local_image(image)
