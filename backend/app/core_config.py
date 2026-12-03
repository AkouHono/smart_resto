import os
from pathlib import Path

from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql+psycopg://restaurant_user:restaurant_password@localhost:5432/restaurant_db",
)
SQL_ECHO = os.getenv("SQL_ECHO", "false").lower() == "true"
CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", "http://localhost:4200").split(",")
    if origin.strip()
]
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO").upper()

# Any localhost port is allowed in development (Flutter web picks a random port).
CORS_ORIGIN_REGEX = os.getenv(
    "CORS_ORIGIN_REGEX", r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"
).strip() or None

# true: apply Alembic migrations at startup. false: create_all (used by the tests).
RUN_MIGRATIONS = os.getenv("RUN_MIGRATIONS", "true").lower() == "true"

# Uploaded pictures, served by the API under /media
MEDIA_DIR = Path(os.getenv("MEDIA_DIR", Path(__file__).resolve().parents[1] / "media"))
MAX_IMAGE_MB = float(os.getenv("MAX_IMAGE_MB", "8"))

# Manager code required for menu/table changes (X-Admin-Key header).
# Empty = no protection (development only).
ADMIN_API_KEY = os.getenv("ADMIN_API_KEY", "").strip()

# n8n notifications (empty URL = notifications disabled)
N8N_WEBHOOK_URL = os.getenv("N8N_WEBHOOK_URL", "").strip()
N8N_WEBHOOK_SECRET = os.getenv("N8N_WEBHOOK_SECRET", "").strip()
WEBHOOK_TIMEOUT_SECONDS = float(os.getenv("WEBHOOK_TIMEOUT_SECONDS", "5"))
