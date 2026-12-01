from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

import app.models  # noqa: F401  (registers every model on Base.metadata)
from app.core_config import CORS_ORIGINS
from app.database.database import Base, engine
from app.routes.categories import router as category_router
from app.routes.customers import router as customer_router
from app.routes.orders import router as order_router
from app.routes.products import router as product_router
from app.routes.tables import router as table_router


@asynccontextmanager
async def lifespan(_: FastAPI):
    # MVP: create tables on startup. Replace with Alembic migrations later.
    Base.metadata.create_all(bind=engine)
    yield


app = FastAPI(
    title="Smart Restaurant API",
    description="API for the Smart Restaurant Ordering & Automation Platform",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(category_router)
app.include_router(product_router)
app.include_router(customer_router)
app.include_router(table_router)
app.include_router(order_router)


@app.get("/", tags=["Health"])
def root():
    return {"message": "Smart Restaurant API is running"}


@app.get("/health", tags=["Health"])
def health():
    return {"status": "healthy"}
