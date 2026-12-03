"""Product pictures uploaded by managers.

Files are stored in MEDIA_DIR/products under a random name and served at /media/products/...
The type is checked from the file content (not the name or the browser's claim).
"""
import logging
import uuid
from pathlib import Path

from fastapi import HTTPException, UploadFile, status

from app import core_config

logger = logging.getLogger(__name__)

MEDIA_URL_PREFIX = "/media/"
PRODUCTS_SUBDIR = "products"


def _detect_extension(head: bytes) -> str | None:
    if head.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if head.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    if head[:4] == b"RIFF" and head[8:12] == b"WEBP":
        return ".webp"
    return None


def media_root() -> Path:
    return Path(core_config.MEDIA_DIR)


async def save_product_image(upload: UploadFile) -> str:
    """Validate and store the picture; returns its public path (/media/products/<name>)."""
    max_bytes = int(core_config.MAX_IMAGE_MB * 1024 * 1024)
    data = await upload.read(max_bytes + 1)
    if len(data) > max_bytes:
        raise HTTPException(
            status.HTTP_413_CONTENT_TOO_LARGE,
            f"Image trop lourde (maximum {core_config.MAX_IMAGE_MB:g} Mo).",
        )
    extension = _detect_extension(data[:16])
    if extension is None:
        raise HTTPException(
            status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            "Format non pris en charge : envoyez une photo JPEG, PNG ou WebP.",
        )

    folder = media_root() / PRODUCTS_SUBDIR
    folder.mkdir(parents=True, exist_ok=True)
    name = f"{uuid.uuid4().hex}{extension}"
    (folder / name).write_bytes(data)
    return f"{MEDIA_URL_PREFIX}{PRODUCTS_SUBDIR}/{name}"


def delete_local_image(url: str | None) -> None:
    """Remove a previously uploaded file. External links (https://...) are left alone."""
    if not url or not url.startswith(f"{MEDIA_URL_PREFIX}{PRODUCTS_SUBDIR}/"):
        return
    name = Path(url).name  # never trust a path from the database blindly
    path = media_root() / PRODUCTS_SUBDIR / name
    try:
        path.unlink(missing_ok=True)
    except OSError as exc:
        logger.warning("Could not delete %s: %s", path, exc)
