from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field

# External http(s) link, or a picture uploaded to this API (/media/products/...)
IMAGE_URL_PATTERN = r"^(https?://\S+|/media/products/[A-Za-z0-9_.-]+)$"


class ProductCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    description: str | None = Field(default=None, max_length=2000)
    price: Decimal = Field(gt=0, max_digits=10, decimal_places=2)
    category_id: int
    is_available: bool = True
    image_url: str | None = Field(default=None, max_length=500, pattern=IMAGE_URL_PATTERN)
    position: int = Field(default=0, ge=0, le=10_000)


class ProductUpdate(BaseModel):
    """All fields optional: only the provided ones are updated."""

    name: str | None = Field(default=None, min_length=1, max_length=150)
    description: str | None = Field(default=None, max_length=2000)
    price: Decimal | None = Field(default=None, gt=0, max_digits=10, decimal_places=2)
    category_id: int | None = None
    is_available: bool | None = None
    image_url: str | None = Field(default=None, max_length=500, pattern=IMAGE_URL_PATTERN)
    position: int | None = Field(default=None, ge=0, le=10_000)


class ProductResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    description: str | None
    price: Decimal
    category_id: int
    is_available: bool
    image_url: str | None = None
    position: int = 0
