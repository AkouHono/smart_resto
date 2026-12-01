from pydantic import BaseModel, ConfigDict, Field


class TableCreate(BaseModel):
    table_number: int = Field(gt=0)
    capacity: int = Field(gt=0, le=50)
    is_available: bool = True


class TableUpdate(BaseModel):
    capacity: int | None = Field(default=None, gt=0, le=50)
    is_available: bool | None = None


class TableResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    table_number: int
    capacity: int
    is_available: bool
