import os
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text

from app.main import app


def post(api, path, body, expected=201):
    response = api.post(path, json=body)
    assert response.status_code == expected, response.text
    return response.json()


@pytest.fixture
def booking_case():
    token = uuid4()
    with TestClient(app) as api:
        client = post(api, "/clients", {
            "email": f"demo-{token.hex}@example.org",
            "first_name": "Demo",
            "last_name": "Guest",
        })
        room_type = post(api, "/room_types", {
            "name": f"Demo {token.hex}",
            "price": "1200.00",
            "capacity": 2,
        })
        room = post(api, "/rooms", {
            "room_number": 1_000_000_000 + token.int % 1_000_000_000,
            "floor": 1,
            "area": "24.00",
            "room_type_id": room_type["id"],
            "status": "occupied",
        })
        body = {
            "client_id": client["id"],
            "check_in_date": "2099-12-10",
            "check_out_date": "2099-12-12",
            "status": "pending",
            "rooms": [{"room_id": room["id"], "price_at_booking": "1200.00"}],
        }
        yield api, room["id"], body


def test_create_booking_is_atomic(booking_case):
    api, _, body = booking_case
    missing_room = 2_147_483_647
    assert api.get(f"/rooms/{missing_room}").status_code == 404

    # Бронь вставляется первой. Ошибка возникает при вставке её номера.
    post(api, "/bookings", {
        **body,
        "rooms": [{"room_id": missing_room, "price_at_booking": "1200.00"}],
    }, expected=409)

    bookings = api.get("/bookings", params={"client_id": body["client_id"]})
    assert bookings.status_code == 200
    assert bookings.json() == []

    booking = post(api, "/bookings", body)
    saved = api.get(f"/bookings/{booking['id']}")
    assert saved.status_code == 200
    assert saved.json()["rooms"] == body["rooms"]


def test_checkout_rolls_back_then_succeeds(booking_case):
    api, room_id, body = booking_case
    booking = post(api, "/bookings", body)
    path = f"/bookings/{booking['id']}"

    for status in ("confirmed", "checked_in"):
        response = api.patch(path, json={"status": status})
        assert response.status_code == 200, response.text

    admin = create_engine(os.environ["TEST_ADMIN_DATABASE_URL"])
    try:
        # Намеренно блокируем только создание уборки для тестового номера.
        with admin.begin() as conn:
            conn.execute(text(
                "ALTER TABLE public.cleanings "
                "ADD CONSTRAINT demo_reject_cleaning "
                f"CHECK (room_id <> {int(room_id)})"
            ))

        try:
            response = api.post(f"{path}/check-out")
            assert response.status_code == 422, response.text
            assert api.get(path).json()["status"] == "checked_in"
            assert api.get(f"/rooms/{room_id}").json()["status"] == "occupied"
        finally:
            with admin.begin() as conn:
                conn.execute(text(
                    "ALTER TABLE public.cleanings "
                    "DROP CONSTRAINT demo_reject_cleaning"
                ))

        response = api.post(f"{path}/check-out")
        assert response.status_code == 200, response.text
        assert response.json()["status"] == "checked_out"
        assert api.get(f"/rooms/{room_id}").json()["status"] == "cleaning"

        repeated = api.post(f"{path}/check-out")
        assert repeated.status_code == 409, repeated.text

        with admin.connect() as conn:
            statuses = conn.execute(text(
                "SELECT status FROM cleanings WHERE room_id = :room_id"
            ), {"room_id": room_id}).scalars().all()
        assert statuses == ["scheduled"]
    finally:
        admin.dispose()