from pathlib import Path

import psycopg
from dotenv import dotenv_values
from psycopg import sql
from sqlalchemy import make_url


def main() -> None:
    project_dir = Path(__file__).resolve().parents[2]
    settings = dotenv_values(project_dir / ".env")
    database_url = make_url(settings["DATABASE_URL"])
    if database_url.username != "hotel_app" or not database_url.password:
        raise SystemExit("DATABASE_URL must specify hotel_app and its password.")
    if settings["DB_USER"] == "hotel_app":
        raise SystemExit("DB_USER must specify a separate database administrator.")

    with psycopg.connect(
        host=database_url.host,
        port=database_url.port,
        dbname=database_url.database,
        user=settings["DB_USER"],
        password=settings["DB_PASSWORD"],
    ) as connection:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1 FROM pg_roles WHERE rolname = 'hotel_app'")
            if cursor.fetchone() is None:
                password_hash = connection.pgconn.encrypt_password(
                    database_url.password.encode(), b"hotel_app", b"scram-sha-256"
                )
                cursor.execute(
                    sql.SQL("CREATE ROLE hotel_app LOGIN PASSWORD {}").format(
                        sql.Literal(password_hash.decode())
                    )
                )

            cursor.execute(
                sql.SQL("GRANT CONNECT ON DATABASE {} TO hotel_app").format(
                    sql.Identifier(database_url.database)
                )
            )
            cursor.execute("GRANT USAGE ON SCHEMA public TO hotel_app")
            cursor.execute(
                "GRANT SELECT (id, email, first_name, last_name, phone) "
                "ON public.clients TO hotel_app"
            )

    print("hotel_app is ready for the current API endpoints.")


if __name__ == "__main__":
    main()
