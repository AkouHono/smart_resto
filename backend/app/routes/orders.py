from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.database.database import get_db
from app.models import Order, OrderStatus
from app.schemas.order import OrderCreate, OrderItemResponse, OrderResponse, OrderStatusUpdate
from app.services import order_service

router = APIRouter(prefix="/orders", tags=["Orders"])


def to_response(order: Order) -> OrderResponse:
    return OrderResponse(
        id=order.id,
        status=order.status,
        total_amount=order.total_amount,
        created_at=order.created_at,
        updated_at=order.updated_at,
        customer=order.customer,
        table_id=order.table_id,
        table_number=order.table.table_number if order.table else None,
        items=[
            OrderItemResponse(
                id=item.id,
                product_id=item.product_id,
                product_name=item.product.name,
                quantity=item.quantity,
                unit_price=item.unit_price,
                subtotal=item.subtotal,
            )
            for item in order.items
        ],
    )


@router.post("/", response_model=OrderResponse, status_code=status.HTTP_201_CREATED)
def create_order(payload: OrderCreate, db: Session = Depends(get_db)):
    """Client: submit an order. Prices and totals are computed by the server."""
    order = order_service.create_order(db, payload)
    # Day 5: trigger the n8n webhook here (in a BackgroundTask, failures must not cancel the order)
    return to_response(order)


@router.get("/", response_model=list[OrderResponse])
def list_orders(status: OrderStatus | None = None, db: Session = Depends(get_db)):
    """Staff dashboard: list orders, optionally filtered by status."""
    return [to_response(o) for o in order_service.list_orders(db, status)]


@router.get("/{order_id}", response_model=OrderResponse)
def get_order(order_id: int, db: Session = Depends(get_db)):
    return to_response(order_service.get_order(db, order_id))


@router.patch("/{order_id}/status", response_model=OrderResponse)
def update_order_status(
    order_id: int, payload: OrderStatusUpdate, db: Session = Depends(get_db)
):
    """Staff: pending -> preparing -> ready -> completed."""
    return to_response(order_service.update_status(db, order_id, payload.status))
