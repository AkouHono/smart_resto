"""Business rules for orders.

Key rules from the product spec:
- never trust a price coming from the browser: prices are read from the database;
- the order and its items are saved in a single transaction;
- the unit price is copied into each OrderItem to keep history.
"""
from collections import OrderedDict
from decimal import Decimal

from fastapi import HTTPException, status
from sqlalchemy import or_
from sqlalchemy.orm import Session, selectinload

from app.models import Customer, Order, OrderItem, OrderStatus, Product, RestaurantTable
from app.schemas.customer import CustomerCreate
from app.schemas.order import OrderCreate

CENT = Decimal("0.01")

# Allowed status transitions (pending -> preparing -> ready -> completed)
ALLOWED_TRANSITIONS: dict[OrderStatus, set[OrderStatus]] = {
    OrderStatus.PENDING: {OrderStatus.PREPARING},
    OrderStatus.PREPARING: {OrderStatus.READY},
    OrderStatus.READY: {OrderStatus.COMPLETED},
    OrderStatus.COMPLETED: set(),
}


def _get_or_create_customer(db: Session, data: CustomerCreate) -> Customer:
    """Reuse an existing customer (same phone, or same email), otherwise create one."""
    filters = [Customer.phone == data.phone]
    if data.email:
        filters.append(Customer.email == data.email)
    customer = db.query(Customer).filter(or_(*filters)).first()
    if customer:
        customer.name = data.name
        return customer

    customer = Customer(name=data.name, phone=data.phone, email=data.email)
    db.add(customer)
    db.flush()  # get the id without committing
    return customer


def _merge_quantities(payload: OrderCreate) -> "OrderedDict[int, int]":
    """Same product sent twice -> one line with summed quantity."""
    quantities: OrderedDict[int, int] = OrderedDict()
    for item in payload.items:
        quantities[item.product_id] = quantities.get(item.product_id, 0) + item.quantity
    return quantities


def create_order(db: Session, payload: OrderCreate) -> Order:
    quantities = _merge_quantities(payload)

    # 1. Check the products exist and are available
    products = {
        p.id: p
        for p in db.query(Product).filter(Product.id.in_(quantities.keys())).all()
    }
    missing = [pid for pid in quantities if pid not in products]
    if missing:
        raise HTTPException(status.HTTP_404_NOT_FOUND, f"Products not found: {missing}")
    unavailable = [products[pid].name for pid in quantities if not products[pid].is_available]
    if unavailable:
        raise HTTPException(
            status.HTTP_409_CONFLICT, f"Products currently unavailable: {', '.join(unavailable)}"
        )

    # 2. Check the table (optional)
    if payload.table_id is not None and not db.get(RestaurantTable, payload.table_id):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Table not found")

    try:
        customer = _get_or_create_customer(db, payload.customer)

        # 3. Compute amounts from database prices
        order = Order(customer=customer, table_id=payload.table_id, status=OrderStatus.PENDING)
        total = Decimal("0")
        for product_id, quantity in quantities.items():
            unit_price = Decimal(products[product_id].price).quantize(CENT)
            subtotal = (unit_price * quantity).quantize(CENT)
            total += subtotal
            order.items.append(
                OrderItem(
                    product_id=product_id,
                    quantity=quantity,
                    unit_price=unit_price,
                    subtotal=subtotal,
                )
            )
        order.total_amount = total

        # 4. Single transaction: order + items (+ new customer)
        db.add(order)
        db.commit()
    except Exception:
        db.rollback()
        raise

    return get_order(db, order.id)


def get_order(db: Session, order_id: int) -> Order:
    order = (
        db.query(Order)
        .options(
            selectinload(Order.items).selectinload(OrderItem.product),
            selectinload(Order.customer),
            selectinload(Order.table),
        )
        .filter(Order.id == order_id)
        .first()
    )
    if not order:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Order not found")
    return order


def list_orders(db: Session, status_filter: OrderStatus | None = None) -> list[Order]:
    query = db.query(Order).options(
        selectinload(Order.items).selectinload(OrderItem.product),
        selectinload(Order.customer),
        selectinload(Order.table),
    )
    if status_filter is not None:
        query = query.filter(Order.status == status_filter)
    return query.order_by(Order.created_at.desc(), Order.id.desc()).all()


def update_status(db: Session, order_id: int, new_status: OrderStatus) -> Order:
    order = get_order(db, order_id)
    if new_status == order.status:
        return order
    if new_status not in ALLOWED_TRANSITIONS[order.status]:
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            f"Cannot change status from {order.status.value} to {new_status.value}",
        )
    order.status = new_status
    db.commit()
    return get_order(db, order_id)
