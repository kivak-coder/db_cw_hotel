import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv
from sqlalchemy import make_url

from create_benchmark_table import main as print_table


WARMUP_RUNS = 2
MEASURED_RUNS = 7
DIRECTORY = Path(__file__).resolve().parent
TABLES = (
    "benchmark.bookings",
    "benchmark.booking_rooms",
    "benchmark.rooms",
    "benchmark.room_types",
    "benchmark.clients",
)


def measure(connection, query: str) -> list[str]:
    for _ in range(WARMUP_RUNS):
        connection.execute(query).fetchall()

    plans = []
    for _ in range(MEASURED_RUNS):
        rows = connection.execute(query).fetchall()
        plans.append("\n".join(row[0] for row in rows))
    return plans


def main() -> None:
    load_dotenv(DIRECTORY.parents[1] / ".env")
    admin_url = os.getenv("TEST_ADMIN_DATABASE_URL")
    if not admin_url:
        raise SystemExit("Укажите TEST_ADMIN_DATABASE_URL с правами администратора БД.")

    dsn = make_url(admin_url).set(drivername="postgresql")
    queries = [
        query.strip()
        for query in (DIRECTORY / "explains.sql").read_text(encoding="utf-8").split(";")
        if query.strip()
    ]
    if len(queries) != 3:
        raise SystemExit("В explains.sql должны быть три запроса A, B и C.")

    results = {}
    with psycopg.connect(dsn.render_as_string(hide_password=False), autocommit=True) as connection:
        version = connection.execute("SHOW server_version").fetchone()[0]
        shared_buffers = connection.execute("SHOW shared_buffers").fetchone()[0]
        header = (
            f"PostgreSQL: {version}\n"
            f"shared_buffers: {shared_buffers}\n"
            "Baseline maintenance: VACUUM (ANALYZE)\n"
            f"Warm-up runs: {WARMUP_RUNS}\n"
            f"Measured runs: {MEASURED_RUNS}\n"
        )

        # Один набор данных используется для обеих серий замеров.
        print("Создание benchmark-схемы...", flush=True)
        connection.execute("SELECT setseed(0.42)")
        connection.execute((DIRECTORY / "benchmark.sql").read_text(encoding="utf-8"))

        connection.execute(f"VACUUM (ANALYZE) {', '.join(TABLES)}")
        for stage in ("before", "after"):
            if stage == "after":
                print("Создание индексов...", flush=True)
                connection.execute((DIRECTORY / "indexes.sql").read_text(encoding="utf-8"))

            for label, query in zip(("A", "B", "C"), queries):
                print(f"{stage}_{label}: прогрев и {MEASURED_RUNS} замеров...", flush=True)
                results[f"{stage}_{label}.txt"] = measure(connection, query)

    # Сохраняем результаты только после успешного завершения эксперимента.
    for filename, plans in results.items():
        report = header + "\n".join(
            f"\n--- Run {run} ---\n{plan}\n"
            for run, plan in enumerate(plans, start=1)
        )
        (DIRECTORY / filename).write_text(report, encoding="utf-8")

    print_table()


if __name__ == "__main__":
    main()
