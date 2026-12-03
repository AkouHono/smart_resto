from decimal import Decimal
from typing import TYPE_CHECKING

from sqlalchemy import ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.database import Base

if TYPE_CHECKING:
    from app.models.category import Category


class Product(Base):
    __tablename__ = "products"

    id: Mapped[int] = mapped_column(primary_key=True, index=True)
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    category_id: Mapped[int] = mapped_column(ForeignKey("categories.id"), nullable=False)
    is_available: Mapped[bool] = mapped_column(default=True, nullable=False)
    # Optional picture shown on the menu (public https URL)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    # Display order inside its category (0 first). Same value -> alphabetical order.
    position: Mapped[int] = mapped_column(Integer, default=0, server_default="0", nullable=False)

    category: Mapped["Category"] = relationship(back_populates="products")
