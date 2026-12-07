from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.db import engine, get_db
from app.main import app


@pytest.fixture
def api(monkeypatch):
    with engine.connect() as connection:
        transaction = connection.begin()

        def test_db():
            # Each request manages a savepoint within the test transaction.
            with Session(bind=connection, join_transaction_mode="create_savepoint") as session:
                yield session

        monkeypatch.setitem(app.dependency_overrides, get_db, test_db)
        try:
            with TestClient(app) as client:
                yield client
        finally:
            transaction.rollback()


def create_record(api, collection, payload):
    response = api.post(collection, json=payload)
    assert response.status_code == 201, response.text
    return response.json()


@pytest.fixture
def guest_payload():
    return {
        "email": f"crud-{uuid4().hex}@example.org",
        "first_name": "Anna",
        "last_name": "Test",
        "phone": "+79990001234",
    }


@pytest.fixture
def client_case(guest_payload):
    return "/clients", guest_payload, {"first_name": "Maria"}, {"email": "invalid"}


@pytest.fixture
def staff_case(guest_payload):
    payload = {**guest_payload, "position": "Receptionist", "salary": "45000.00"}
    return "/staff", payload, {"salary": "48000.00"}, {"salary": "-1.00"}


@pytest.fixture
def room_type_case():
    payload = {
        "name": f"CRUD type {uuid4().hex}",
        "price": "1200.00",
        "capacity": 2,
        "description": "Test room type",
    }
    return "/room_types", payload, {"capacity": 3}, {"capacity": 0}


@pytest.fixture
def room_case(api, room_type_case):
    collection, payload, _, _ = room_type_case
    room_type = create_record(api, collection, payload)
    payload = {
        "room_number": 1_000_000_000 + uuid4().int % 1_000_000_000,
        "floor": 1,
        "area": "24.00",
        "room_type_id": room_type["id"],
        "status": "available",
    }
    return "/rooms", payload, {"floor": 2}, {"area": "0.00"}


@pytest.fixture
def cleaning_case(api, room_case):
    collection, payload, _, _ = room_case
    room = create_record(api, collection, payload)
    payload = {
        "room_id": room["id"],
        "scheduled_at": "2099-12-10T09:00:00Z",
        "status": "scheduled",
    }
    return "/cleanings", payload, {"status": "in_progress"}, {"status": "invalid"}


@pytest.fixture
def crud_case(request):
    return request.getfixturevalue(request.param)


UNIQUE_CASES = [
    pytest.param("client_case", id="clients"),
    pytest.param("staff_case", id="staff"),
    pytest.param("room_type_case", id="room_types"),
    pytest.param("room_case", id="rooms"),
]
CRUD_CASES = [*UNIQUE_CASES, pytest.param("cleaning_case", id="cleanings")]


@pytest.mark.parametrize("crud_case", CRUD_CASES, indirect=True)
def test_create_read_update_delete_then_get_returns_404(api, crud_case):
    collection, payload, changes, _ = crud_case
    created = create_record(api, collection, payload)
    path = f"{collection}/{created['id']}"

    original_values = {field: payload[field] for field in changes}
    assert {field: created[field] for field in changes} == original_values

    response = api.get(path)
    assert response.status_code == 200, response.text
    assert response.json() == created

    response = api.put(path, json={**payload, **changes})
    assert response.status_code == 200, response.text
    assert response.json() == {**created, **changes}

    response = api.get(path)
    assert response.status_code == 200, response.text
    assert response.json() == {**created, **changes}

    response = api.patch(path, json=original_values)
    assert response.status_code == 200, response.text
    assert response.json() == created

    response = api.get(path)
    assert response.status_code == 200, response.text
    assert response.json() == created

    response = api.delete(path)
    assert response.status_code == 204, response.text
    assert response.content == b""

    response = api.get(path)
    assert response.status_code == 404, response.text


@pytest.mark.parametrize("crud_case", CRUD_CASES, indirect=True)
def test_create_with_invalid_data_returns_422(api, crud_case):
    collection, payload, _, invalid_values = crud_case
    response = api.post(collection, json={**payload, **invalid_values})
    assert response.status_code == 422, response.text
    assert response.json()["detail"][0]["loc"] == ["body", next(iter(invalid_values))]


@pytest.mark.parametrize("crud_case", UNIQUE_CASES, indirect=True)
def test_create_duplicate_returns_409_and_keeps_original(api, crud_case):
    collection, payload, _, _ = crud_case
    created = create_record(api, collection, payload)

    response = api.post(collection, json=payload)
    assert response.status_code == 409, response.text

    response = api.get(f"{collection}/{created['id']}")
    assert response.status_code == 200, response.text
    assert response.json() == created
