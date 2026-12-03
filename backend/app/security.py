"""Minimal staff protection for the MVP.

Staff and managers send the code in the X-Admin-Key header. When ADMIN_API_KEY is
empty, everything stays open (local development). Real accounts, roles and
permissions must replace this before production (spec section 7.3).
"""
import secrets

from fastapi import Header, HTTPException, status

from app import core_config


def require_staff(x_admin_key: str | None = Header(default=None)) -> None:
    expected = core_config.ADMIN_API_KEY
    if not expected:
        return
    if not x_admin_key or not secrets.compare_digest(x_admin_key, expected):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Code d'accès personnel manquant ou invalide",
        )
