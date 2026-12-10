import os
from pathlib import Path

import psycopg
import pytest
from sqlalchemy import make_url


def test_postgresql_integrity_constraints():
    admin_url = os.getenv("TEST_ADMIN_DATABASE_URL")
    if not admin_url:
        pytest.fail(
            "Set TEST_ADMIN_DATABASE_URL for the test PostgreSQL database.",
            pytrace=False,
        )

    script = Path(__file__).with_name("constraints_test.sql")
    dsn = make_url(admin_url).set(drivername="postgresql")
    # The script already controls its transaction with BEGIN and ROLLBACK.
    with psycopg.connect(
        dsn.render_as_string(hide_password=False),
        autocommit=True,
    ) as connection:
        connection.add_notice_handler(
            lambda notice: print(notice.message_primary)
        )
        try:
            connection.execute(script.read_text(encoding="utf-8-sig"))
        except psycopg.Error as error:
            pytest.fail(f"{script.name}: {error}", pytrace=False)
