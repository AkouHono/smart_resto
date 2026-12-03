from pathlib import Path

import pytest

from app import core_config

# Smallest valid headers are enough: the API checks the content signature.
PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 64
JPEG = b"\xff\xd8\xff\xe0" + b"\x00" * 64
WEBP = b"RIFF\x24\x00\x00\x00WEBPVP8 " + b"\x00" * 64


def upload(client, product_id, data, name="photo.png", mime="image/png", headers=None):
    return client.post(
        f"/products/{product_id}/image",
        files={"file": (name, data, mime)},
        headers=headers or {},
    )


def stored_file(url: str) -> Path:
    return Path(core_config.MEDIA_DIR) / "products" / Path(url).name


@pytest.mark.parametrize("data,ext", [(PNG, ".png"), (JPEG, ".jpg"), (WEBP, ".webp")])
def test_upload_and_serve_picture(client, menu, data, ext):
    pid = menu["burger"]["id"]
    r = upload(client, pid, data)
    assert r.status_code == 200, r.text
    url = r.json()["image_url"]
    assert url.startswith("/media/products/") and url.endswith(ext)

    served = client.get(url)
    assert served.status_code == 200
    assert served.content == data
    assert client.get(f"/products/{pid}").json()["image_url"] == url


def test_replacing_or_removing_a_picture_deletes_the_old_file(client, menu):
    pid = menu["burger"]["id"]
    first = upload(client, pid, PNG).json()["image_url"]
    second = upload(client, pid, JPEG, name="b.jpg", mime="image/jpeg").json()["image_url"]
    assert not stored_file(first).exists()
    assert stored_file(second).exists()

    # Saving the edit form again keeps the uploaded picture
    r = client.patch(f"/products/{pid}", json={"name": "Burger maison", "image_url": second})
    assert r.status_code == 200 and r.json()["image_url"] == second
    assert stored_file(second).exists()

    assert client.delete(f"/products/{pid}/image").json()["image_url"] is None
    assert not stored_file(second).exists()


def test_deleting_the_product_deletes_its_picture(client, menu):
    pid = menu["soup"]["id"]
    url = upload(client, pid, PNG).json()["image_url"]
    assert client.delete(f"/products/{pid}").status_code == 204
    assert not stored_file(url).exists()


def test_rejects_files_that_are_not_pictures(client, menu):
    pid = menu["burger"]["id"]
    # Named .png but it is a script
    r = upload(client, pid, b"<script>alert(1)</script>", name="x.png")
    assert r.status_code == 415
    assert client.get(f"/products/{pid}").json()["image_url"] is None


def test_rejects_too_large_pictures(client, menu, monkeypatch):
    monkeypatch.setattr(core_config, "MAX_IMAGE_MB", 0.001)  # ~1 KB
    r = upload(client, menu["burger"]["id"], PNG + b"\x00" * 2048)
    assert r.status_code == 413
    assert "Mo" in r.json()["detail"]


def test_image_url_cannot_point_elsewhere_on_the_server(client, menu):
    pid = menu["burger"]["id"]
    for bad in ("/media/products/../../.env", "/etc/passwd", "javascript:alert(1)"):
        assert client.patch(f"/products/{pid}", json={"image_url": bad}).status_code == 422


def test_upload_requires_staff_code(client, menu, monkeypatch):
    monkeypatch.setattr(core_config, "ADMIN_API_KEY", "code")
    pid = menu["burger"]["id"]
    assert upload(client, pid, PNG).status_code == 401
    assert upload(client, pid, PNG, headers={"X-Admin-Key": "code"}).status_code == 200
    assert client.delete(f"/products/{pid}/image").status_code == 401


def test_pictures_are_served_with_cors_for_flutter_web(client, menu):
    url = upload(client, menu["burger"]["id"], PNG).json()["image_url"]
    r = client.get(url, headers={"Origin": "http://localhost:61421"})
    assert r.headers.get("access-control-allow-origin") == "http://localhost:61421"
