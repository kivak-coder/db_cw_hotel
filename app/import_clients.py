import argparse
import csv
import sys
from pathlib import Path

from pydantic import ValidationError
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from .shemas import ClientWrite


class ClientImportError(Exception):
    """Ошибка, при которой весь пакет клиентов отклоняется."""


def read_clients(path: Path) -> list[tuple[int, ClientWrite]]:
    clients = []
    errors = []
    seen = {"email": {}, "passport": {}}
    required_fields = {"email", "first_name", "last_name"}
    optional_fields = {"phone", "passport"}

    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.reader(stream, strict=True)
        header = next(reader, None)
        if not header:
            raise ClientImportError("CSV-файл пуст или не содержит заголовка.")

        fields = set(header)
        if len(fields) != len(header):
            raise ClientImportError("Заголовок CSV содержит повторяющиеся столбцы.")
        if not required_fields <= fields <= required_fields | optional_fields:
            raise ClientImportError(
                "Обязательные столбцы: email, first_name, last_name. "
                "Дополнительные: phone, passport."
            )

        for values in reader:
            if not values:
                continue

            line = reader.line_num
            if len(values) != len(header):
                errors.append(f"Строка {line}: неверное количество столбцов.")
                continue

            payload: dict[str, str | None] = {
                field: value.strip() for field, value in zip(header, values)
            }
            for field in optional_fields & fields:
                payload[field] = payload[field] or None

            try:
                client = ClientWrite.model_validate(payload)
            except ValidationError as error:
                for issue in error.errors():
                    field = ".".join(map(str, issue["loc"]))
                    errors.append(f"Строка {line}, {field}: {issue['msg']}")
                continue

            for field, value in (("email", client.email), ("passport", client.passport)):
                if value is None:
                    continue
                previous = seen[field].setdefault(value, line)
                if previous != line:
                    errors.append(
                        f"Строка {line}, {field}: дубликат строки {previous}."
                    )

            clients.append((line, client))

    if errors:
        raise ClientImportError("\n".join(errors))
    if not clients:
        raise ClientImportError("CSV-файл не содержит клиентов для загрузки.")

    return clients


def insert_clients(session: Session, clients: list[tuple[int, ClientWrite]]) -> int:
    from .models import Client

    table = Client.__table__
    statement = insert(table).on_conflict_do_nothing().returning(table.c.email)
    rows = [client.model_dump() for _, client in clients]

    with session.begin():
        # PostgreSQL пропускает строки с конфликтом UNIQUE. По RETURNING
        # определяем, какие клиенты не вставились, и откатываем весь пакет.
        inserted = set(session.execute(statement, rows).scalars())
        conflicts = [
            f"Строка {line}: конфликт уникальности email или паспорта."
            for line, client in clients
            if client.email not in inserted
        ]
        if len(inserted) != len(clients):
            raise ClientImportError(
                "\n".join(conflicts) or "Не удалось вставить все строки пакета."
            )

    return len(inserted)


def main() -> int:
    parser = argparse.ArgumentParser(description="Пакетный импорт клиентов из CSV")
    parser.add_argument("file", type=Path, help="Путь к CSV-файлу в кодировке UTF-8")
    args = parser.parse_args()

    try:
        # Сначала проверяем весь файл, затем открываем транзакцию.
        clients = read_clients(args.file)
        from .db import SessionLocal

        with SessionLocal() as session:
            count = insert_clients(session, clients)
    except ClientImportError as error:
        detail = str(error)
    except (OSError, UnicodeError, csv.Error):
        detail = "Не удалось прочитать CSV. Проверьте путь, кодировку UTF-8 и формат файла."
    except ValidationError:
        detail = "Проверьте настройку DATABASE_URL в .env."
    except SQLAlchemyError as error:
        sqlstate = getattr(getattr(error, "orig", None), "sqlstate", None)
        detail = f"Ошибка PostgreSQL (SQLSTATE {sqlstate or 'неизвестен'})."
    else:
        print(f"Импорт завершён. Загружено клиентов: {count}.")
        return 0

    print(f"Импорт отменён.\n{detail}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
