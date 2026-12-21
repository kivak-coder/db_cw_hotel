from uuid import uuid4

import pytest
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db import engine
from app.import_clients import ClientImportError, insert_clients, read_clients
from app.models import Client


HEADER = "email,first_name,last_name,phone,passport\n"


def make_csv(tmp_path, contents):
    path = tmp_path / "clients.csv"
    path.write_text(contents, encoding="utf-8-sig")
    return path


@pytest.fixture
def db_session():
    with engine.connect() as connection:
        transaction = connection.begin()
        try:
            with Session(bind=connection, join_transaction_mode="create_savepoint") as session:
                yield session
        finally:
            transaction.rollback()


def test_csv_preserves_passport_and_converts_empty_values_to_none(tmp_path):
    path = make_csv(tmp_path, HEADER + "guest@example.org,Анна,Иванова,,0123456789\n")

    [(line, client)] = read_clients(path)

    assert line == 2
    assert client.first_name == "Анна"
    assert client.phone is None
    assert client.passport == "0123456789"


@pytest.mark.parametrize(("contents", "expected_message"), [
    (HEADER + "wrong-email,Anna,Test,123,1234\n", "Строка 2, email"),
    (HEADER + "guest@example.org,Anna,Test,\n", "неверное количество столбцов"),
    (HEADER + "guest@example.org,Anna,Test,,,extra\n", "неверное количество столбцов"),
    (HEADER, "не содержит клиентов"),
    ("email,first_name\n", "Обязательные столбцы"),
    ("email,first_name,last_name,email\n", "повторяющиеся столбцы"),
    (HEADER + "guest@example.org,Anna,Test,,\n"
     "guest@example.org,Boris,Test,,\n", "Строка 3, email: дубликат строки 2"),
    (HEADER + "anna@example.org,Anna,Test,,0123456789\n"
     "boris@example.org,Boris,Test,,0123456789\n", "Строка 3, passport: дубликат строки 2"),
])
def test_invalid_csv_rejected_before_import(tmp_path, contents, expected_message):
    path = make_csv(tmp_path, contents)

    with pytest.raises(ClientImportError, match=expected_message):
        read_clients(path)


def test_import_saves_all_clients(db_session, tmp_path):
    first_email = f"import-{uuid4().hex}@example.org"
    second_email = f"import-{uuid4().hex}@example.org"
    path = make_csv(tmp_path, HEADER +
                    f"{first_email},Anna,Test,,\n"
                    f"{second_email},Boris,Test,,\n")

    assert insert_clients(db_session, read_clients(path)) == 2

    saved = db_session.execute(
        select(Client.email, Client.first_name)
        .where(Client.email.in_([first_email, second_email]))
    ).all()
    assert set(saved) == {(first_email, "Anna"), (second_email, "Boris")}


@pytest.mark.parametrize("field", ["email", "passport"])
def test_conflict_with_existing_client_rolls_back_entire_batch(db_session, tmp_path, field):
    existing_email = f"import-{uuid4().hex}@example.org"
    existing_passport = f"{uuid4().int % 1_000_000_000:010d}"
    first_email = f"import-{uuid4().hex}@example.org"
    second_email = f"import-{uuid4().hex}@example.org"

    path = make_csv(tmp_path, HEADER +
                    f"{existing_email},Existing,Client,,{existing_passport}\n")
    assert insert_clients(db_session, read_clients(path)) == 1

    conflict_email = existing_email if field == "email" else second_email
    conflict_passport = existing_passport if field == "passport" else ""
    path = make_csv(tmp_path, HEADER +
                    f"{first_email},New,Client,,\n"
                    f"{conflict_email},Duplicate,Client,,{conflict_passport}\n")

    with pytest.raises(ClientImportError, match="Строка 3: конфликт уникальности"):
        insert_clients(db_session, read_clients(path))

    saved = db_session.execute(
        select(Client.email, Client.first_name)
        .where(Client.email.in_([existing_email, first_email, second_email]))
    ).all()
    assert saved == [(existing_email, "Existing")]
