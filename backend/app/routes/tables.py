from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.database import get_db
from app.models.restaurant_table import RestaurantTable
from app.schemas.restaurant_table import TableCreate, TableResponse, TableUpdate
from app.security import require_staff

router = APIRouter(prefix="/tables", tags=["Tables"])
staff_only = [Depends(require_staff)]


@router.post(
    "/",
    response_model=TableResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=staff_only,
)
def create_table(table: TableCreate, db: Session = Depends(get_db)):
    exists = (
        db.query(RestaurantTable)
        .filter(RestaurantTable.table_number == table.table_number)
        .first()
    )
    if exists:
        raise HTTPException(status.HTTP_409_CONFLICT, "Table with this number already exists")
    new_table = RestaurantTable(**table.model_dump())
    db.add(new_table)
    db.commit()
    db.refresh(new_table)
    return new_table


@router.get("/", response_model=list[TableResponse])
def get_tables(db: Session = Depends(get_db)):
    return db.query(RestaurantTable).order_by(RestaurantTable.table_number).all()


@router.get("/{table_id}", response_model=TableResponse)
def get_table(table_id: int, db: Session = Depends(get_db)):
    table = db.get(RestaurantTable, table_id)
    if not table:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Table not found")
    return table


@router.patch("/{table_id}", response_model=TableResponse, dependencies=staff_only)
def update_table(table_id: int, payload: TableUpdate, db: Session = Depends(get_db)):
    table = db.get(RestaurantTable, table_id)
    if not table:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Table not found")
    for field, value in payload.model_dump(exclude_unset=True, exclude_none=True).items():
        setattr(table, field, value)
    db.commit()
    db.refresh(table)
    return table
