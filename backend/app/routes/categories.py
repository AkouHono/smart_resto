from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.database import get_db
from app.models.category import Category
from app.models.product import Product
from app.schemas.category import CategoryCreate, CategoryResponse, CategoryUpdate
from app.security import require_staff

router = APIRouter(prefix="/categories", tags=["Categories"])
staff_only = [Depends(require_staff)]


def _ensure_unique_name(db: Session, name: str, exclude_id: int | None = None) -> None:
    query = db.query(Category).filter(Category.name == name)
    if exclude_id is not None:
        query = query.filter(Category.id != exclude_id)
    if query.first():
        raise HTTPException(status.HTTP_409_CONFLICT, "Category with this name already exists")


def _get_or_404(db: Session, category_id: int) -> Category:
    category = db.get(Category, category_id)
    if not category:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Category not found")
    return category


@router.post(
    "/",
    response_model=CategoryResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=staff_only,
)
def create_category(category: CategoryCreate, db: Session = Depends(get_db)):
    _ensure_unique_name(db, category.name)
    new_category = Category(**category.model_dump())
    db.add(new_category)
    db.commit()
    db.refresh(new_category)
    return new_category


@router.get("/", response_model=list[CategoryResponse])
def get_categories(db: Session = Depends(get_db)):
    """Menu order: position, then name."""
    return db.query(Category).order_by(Category.position, Category.name).all()


@router.get("/{category_id}", response_model=CategoryResponse)
def get_category(category_id: int, db: Session = Depends(get_db)):
    return _get_or_404(db, category_id)


@router.patch("/{category_id}", response_model=CategoryResponse, dependencies=staff_only)
def update_category(category_id: int, payload: CategoryUpdate, db: Session = Depends(get_db)):
    category = _get_or_404(db, category_id)
    changes = payload.model_dump(exclude_unset=True)
    for field in ("name", "position"):
        if field in changes and changes[field] is None:
            raise HTTPException(422, f"Field {field} cannot be null")
    if "name" in changes:
        _ensure_unique_name(db, changes["name"], exclude_id=category_id)
    for field, value in changes.items():
        setattr(category, field, value)
    db.commit()
    db.refresh(category)
    return category


@router.delete(
    "/{category_id}", status_code=status.HTTP_204_NO_CONTENT, dependencies=staff_only
)
def delete_category(category_id: int, db: Session = Depends(get_db)):
    """Only an empty category can be deleted (move or delete its products first)."""
    category = _get_or_404(db, category_id)
    if db.query(Product).filter(Product.category_id == category_id).first():
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            "Cette catégorie contient encore des produits : déplacez-les ou supprimez-les d'abord.",
        )
    db.delete(category)
    db.commit()
