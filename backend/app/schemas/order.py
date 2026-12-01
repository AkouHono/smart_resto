from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field

from app.models.order import OrderStatus
from app.schemas.customer import CustomerCreate, CustomerResponse


class OrderItemCreate(BaseModel):
    product_id: int
    quantity: int = Field(gt=0, le=50)


class OrderCreate(BaseModel):
    """What the browser sends. No price here: the backend computes everything."""

    customer: CustomerCreate
    table_id: int | None = None
    items: list[OrderItemCreate] = Field(min_length=1)


class OrderStatusUpdate(BaseModel):
    status: OrderStatus


class OrderItemResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    product_id: int
    product_name: str
    quantity: int
    unit_price: Decimal
    subtotal: Decimal


class OrderResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    status: OrderStatus
    total_amount: Decimal
    created_at: datetime
    updated_at: datetime
    customer: CustomerResponse
    table_id: int | None
    table_number: int | None
    items: list[OrderItemResponse]
