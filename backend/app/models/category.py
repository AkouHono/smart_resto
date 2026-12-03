from typing import TYPE_CHECKING

from sqlalchemy import Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.database import Base

if TYPE_CHECKING:
    from app.models.product import Product


class Category(Base):
    __tablename__ = "categories"

    id: Mapped[int] = mapped_column(primary_key=True, index=True)
    name: Mapped[str] = mapped_column(String(100), unique=True, nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    # Display order on the menu (0 first). Same value -> alphabetical order.
    position: Mapped[int] = mapped_column(Integer, default=0, server_default="0", nullable=False)

    products: Mapped[list["Product"]] = relationship(back_populates="category")
