import logging
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError, OperationalError
from sqlalchemy.orm import Session

import app.models  # noqa: F401  (registers every model on Base.metadata)
from app import core_config
from app.core_config import CORS_ORIGIN_REGEX, CORS_ORIGINS, LOG_LEVEL, N8N_WEBHOOK_URL
from app.database.database import Base, engine, get_db
from app.security import require_staff
from app.routes.categories import router as category_router
from app.routes.customers import router as customer_router
from app.routes.orders import router as order_router
from app.routes.products import router as product_router
from app.routes.tables import router as table_router

logging.basicConfig(
    level=LOG_LEVEL,
    format="%(asctime)s %(levelname)-7s %(name)s - %(message)s",
)
logger = logging.getLogger("app")


@asynccontextmanager
async def lifespan(_: FastAPI):
    if core_config.RUN_MIGRATIONS:
        from app.database.migrations import run_migrations

        run_migrations()
    else:
        Base.metadata.create_all(bind=engine)
    if not core_config.ADMIN_API_KEY:
        logger.warning("ADMIN_API_KEY is empty: staff and menu routes are NOT protected")
    if N8N_WEBHOOK_URL:
        logger.info("n8n notifications enabled -> %s", N8N_WEBHOOK_URL)
    else:
        logger.info("n8n notifications disabled (N8N_WEBHOOK_URL is empty)")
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
    allow_origin_regex=CORS_ORIGIN_REGEX,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(IntegrityError)
async def integrity_error_handler(_: Request, exc: IntegrityError):
    # e.g. two simultaneous requests creating the same table number or category name
    logger.warning("Integrity error: %s", exc.orig)
    return JSONResponse(
        status_code=status.HTTP_409_CONFLICT,
        content={"detail": "This data conflicts with an existing record (duplicate or invalid reference)."},
    )


@app.exception_handler(OperationalError)
async def database_unavailable_handler(_: Request, exc: OperationalError):
    logger.error("Database error: %s", exc.orig)
    return JSONResponse(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        content={"detail": "Database unavailable, please try again later."},
    )


# Uploaded pictures (product photos). CORS applies too, so Flutter web can display them.
core_config.MEDIA_DIR.mkdir(parents=True, exist_ok=True)
app.mount("/media", StaticFiles(directory=core_config.MEDIA_DIR), name="media")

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


@app.get("/auth/check", tags=["Staff"], dependencies=[Depends(require_staff)])
def auth_check():
    """Staff login: returns 200 if the X-Admin-Key header is valid, 401 otherwise."""
    return {"status": "ok", "protected": bool(core_config.ADMIN_API_KEY)}


@app.get("/health/db", tags=["Health"])
def health_db(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
    except Exception as exc:  # noqa: BLE001
        logger.error("Database health check failed: %s", exc)
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content={"status": "unhealthy", "database": "unreachable"},
        )
    return {"status": "healthy", "database": "reachable"}
