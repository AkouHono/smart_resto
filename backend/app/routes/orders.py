from fastapi import APIRouter, BackgroundTasks, Depends, status
from sqlalchemy.orm import Session

from app.database.database import get_db
from app.models import Order, OrderStatus
from app.schemas.order import OrderCreate, OrderItemResponse, OrderResponse, OrderStatusUpdate
from app.security import require_staff
from app.services import notification_service, order_service

router = APIRouter(prefix="/orders", tags=["Orders"])
staff_only = [Depends(require_staff)]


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
def create_order(
    payload: OrderCreate,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
):
    """Client: submit an order. Prices and totals are computed by the server."""
    response = to_response(order_service.create_order(db, payload))
    # The order is already committed: the notification runs after the response
    # and can never cancel it.
    background_tasks.add_task(
        notification_service.send_order_event,
        notification_service.EVENT_ORDER_CREATED,
        response,
    )
    return response


@router.get("/", response_model=list[OrderResponse], dependencies=staff_only)
def list_orders(status: OrderStatus | None = None, db: Session = Depends(get_db)):
    """Staff dashboard: list orders, optionally filtered by status."""
    return [to_response(o) for o in order_service.list_orders(db, status)]


@router.get("/{order_id}", response_model=OrderResponse, dependencies=staff_only)
def get_order(order_id: int, db: Session = Depends(get_db)):
    return to_response(order_service.get_order(db, order_id))


@router.patch("/{order_id}/status", response_model=OrderResponse, dependencies=staff_only)
def update_order_status(
    order_id: int,
    payload: OrderStatusUpdate,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
):
    """Staff: pending -> preparing -> ready -> completed."""
    previous_status = order_service.get_order(db, order_id).status
    response = to_response(order_service.update_status(db, order_id, payload.status))
    if response.status != previous_status:
        background_tasks.add_task(
            notification_service.send_order_event,
            notification_service.EVENT_ORDER_STATUS_CHANGED,
            response,
        )
    return response
