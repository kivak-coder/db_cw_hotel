import os
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.exc import DBAPIError

from app.db import engine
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
            "status": "available",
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
    assert api.get(f"/rooms/{room_id}").json()["status"] == "occupied"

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
            room = api.get(f"/rooms/{room_id}").json()
            assert room["status"] == "occupied"
            with admin.connect() as conn:
                booking_audit_count = conn.scalar(
                    text(
                        "SELECT count(*) FROM bookings_audit "
                        "WHERE booking_id = :booking_id "
                        "AND new_status='checked_out'"
                    ),
                    {"booking_id": booking["id"]},
                )
                room_audit_count = conn.scalar(
                    text(
                        "SELECT count(*) FROM rooms_audit "
                        "WHERE room_id = :room_id AND new_status = 'cleaning'"
                    ),
                    {"room_id": room_id},
                )
                cleaning_count = conn.scalar(
                    text(
                        "SELECT count(*) FROM cleanings "
                        "WHERE room_id = :room_id"
                    ),
                    {"room_id": room_id},
                )
                assert booking_audit_count == 0
                assert room_audit_count == 0
                assert cleaning_count == 0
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


def test_only_checkout_operation_can_transition_booking_to_checked_out(
    booking_case,
):
    api, room_id, body = booking_case
    post(api, "/bookings", {**body, "status": "checked_out"}, expected=422)
    booking = post(api, "/bookings", body)
    path = f"/bookings/{booking['id']}"
    for status in ("confirmed", "checked_in"):
        response = api.patch(path, json={"status": status})
        assert response.status_code == 200, response.text

    responses = (
        api.patch(path, json={"status": "checked_out"}),
        api.put(path, json={**body, "status": "checked_out"}),
    )
    for response in responses:
        assert response.status_code == 409, response.text
        assert "/check-out" in response.json()["detail"]

    assert api.get(path).json()["status"] == "checked_in"
    assert api.get(f"/rooms/{room_id}").json()["status"] == "occupied"


def test_sql_booking_operations_preserve_conflict_code_and_rollback(
    booking_case,
):
    _, room_id, body = booking_case
    params = {"client": body["client_id"], "room": room_id}
    create = text(
        "SELECT create_booking("
        ":client, :room, DATE '2099-12-10', DATE '2099-12-12')"
    )
    with engine.connect() as conn:
        booking_id = conn.scalar(create, params)
        booking_price = conn.scalar(
            text("SELECT calculate_booking_price(:id)"),
            {"id": booking_id},
        )
        assert booking_price == 2400

        with pytest.raises(DBAPIError) as error, conn.begin_nested():
            conn.scalar(create, params)
        sqlstate = getattr(error.value.orig, "sqlstate", None)
        assert sqlstate == "P1002"
        assert conn.scalar(text(
            "SELECT count(*) FROM bookings WHERE client_id = :client"
        ), params) == 1

        conn.execute(text("SELECT cancel_booking(:id)"), {"id": booking_id})
        assert conn.scalar(text(
            "SELECT status FROM bookings WHERE id = :id"
        ), {"id": booking_id}) == "cancelled"
        assert conn.scalar(create, params) != booking_id


def test_audit_captures_insert_update_and_delete_for_bookings_and_rooms(
    booking_case,
):
    api, room_id, body = booking_case
    booking = post(api, "/bookings", body)
    booking_path = f"/bookings/{booking['id']}"
    room_path = f"/rooms/{room_id}"

    response = api.patch(booking_path, json={"check_out_date": "2099-12-13"})
    assert response.status_code == 200, response.text
    for _ in range(2):
        response = api.patch(room_path, json={"floor": 2})
        assert response.status_code == 200, response.text
    for path in (booking_path, room_path):
        response = api.delete(path)
        assert response.status_code == 204, response.text

    admin = create_engine(os.environ["TEST_ADMIN_DATABASE_URL"])
    try:
        with admin.connect() as conn:
            booking_audit = conn.execute(
                text(
                    "SELECT operation, changed_data, changed_dt "
                    "FROM bookings_audit WHERE booking_id = :id "
                    "ORDER BY audit_id"
                ),
                {"id": booking["id"]},
            ).mappings().all()
            room_audit = conn.execute(
                text(
                    "SELECT operation, changed_data, changed_dt "
                    "FROM rooms_audit WHERE room_id = :id "
                    "ORDER BY audit_id"
                ),
                {"id": room_id},
            ).mappings().all()
    finally:
        admin.dispose()

    for journal, field, before, after in (
        (booking_audit, "check_out_date", "2099-12-12", "2099-12-13"),
        (room_audit, "floor", 1, 2),
    ):
        operations = [row["operation"] for row in journal]
        assert operations == ["INSERT", "UPDATE", "DELETE"]
        assert all(row["changed_dt"] is not None for row in journal)
        insert_data, update_data, delete_data = (
            row["changed_data"] for row in journal
        )
        assert insert_data["old"] is None
        assert insert_data["new"][field] == before
        assert update_data["old"][field] == before
        assert update_data["new"][field] == after
        assert delete_data["old"][field] == after
        assert delete_data["new"] is None
