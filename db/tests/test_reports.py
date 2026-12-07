from datetime import date
from decimal import Decimal
from pathlib import Path
from uuid import uuid4

import pytest
from sqlalchemy import insert

from app.db import engine
from app.models import Booking, BookingRoom, Client, Room, RoomType
from app.routers.reports import monthly_occupancy, room_type_performance


@pytest.fixture
def report_data():
    token = uuid4()
    room_type_name = f"Report type {token.hex}"
    room_number = 1_000_000_000 + 2 * (token.int % 500_000_000)

    # Closing the connection rolls back the fixture data with the report reads.
    with engine.connect() as connection:
        client_id = connection.execute(
            insert(Client).values(
                email=f"report-{token.hex}@example.org",
                first_name="Report",
                last_name="Guest",
            ).returning(Client.id)
        ).scalar_one()
        room_type_id = connection.execute(
            insert(RoomType).values(name=room_type_name, price=3000, capacity=2)
            .returning(RoomType.id)
        ).scalar_one()
        first_room, second_room = connection.execute(
            insert(Room).returning(Room.id, sort_by_parameter_order=True),
            [
                {"room_number": room_number, "floor": 1, "area": 20, "room_type_id": room_type_id},
                {"room_number": room_number + 1, "floor": 2, "area": 30, "room_type_id": room_type_id},
            ],
        ).scalars().all()

        stays = [
            (first_room, date(2099, 1, 31), date(2099, 2, 2), "confirmed", 3000),
            (second_room, date(2099, 2, 2), date(2099, 2, 3), "checked_out", 5000),
            (second_room, date(2099, 1, 31), date(2099, 2, 1), "cancelled", 9000),
        ]
        for room_id, check_in, check_out, status, price in stays:
            booking_id = connection.execute(
                insert(Booking).values(
                    client_id=client_id,
                    check_in_date=check_in,
                    check_out_date=check_out,
                    status=status,
                ).returning(Booking.id)
            ).scalar_one()
            connection.execute(
                insert(BookingRoom).values(
                    booking_id=booking_id, room_id=room_id, price_at_booking=price
                )
            )

        yield connection, room_type_id, room_type_name


def test_room_type_revenue_totals_8000_excluding_cancelled_bookings(report_data):
    connection, _, room_type_name = report_data
    rows = connection.execute(room_type_performance).mappings()
    row, = (row for row in rows if row["Тип номера"] == room_type_name)

    assert row["Кол-во бронирований"] == 2
    assert row["Общая выручка (руб.)"] == Decimal("8000.00")
    assert row["Средний чек (руб.)"] == Decimal("4000.00")


def test_monthly_occupancy_counts_cross_month_stay_and_reports_1_61_percent_in_january(
    report_data,
):
    connection, room_type_id, _ = report_data
    rows = connection.execute(monthly_occupancy).mappings()
    months = {
        row["month"]: row for row in rows if row["room_type_id"] == room_type_id
    }

    january = months[date(2099, 1, 1)]
    assert january["booked_room_nights"] == 1
    assert january["total_room_nights"] == 62
    assert january["occupancy_percent"] == Decimal("1.61")

    february = months[date(2099, 2, 1)]
    assert february["booked_room_nights"] == 2
    assert february["total_room_nights"] == 56
    assert february["occupancy_percent"] == Decimal("3.57")
    assert february["change_from_previous_month_pp"] == Decimal("1.96")


def test_room_inventory_counts_two_rooms_with_average_area_25(report_data):
    connection, _, room_type_name = report_data
    query_file = Path(__file__).resolve().parents[1] / "queries" / "agregates.sql"
    # Room inventory is the first of three independent queries in this file.
    inventory_query = query_file.read_text(encoding="utf-8").split(";", 1)[0]
    rows = connection.exec_driver_sql(inventory_query).mappings()
    row, = (row for row in rows if row["room_type_name"] == room_type_name)

    assert row["total_rooms"] == 2
    assert row["average_area"] == Decimal("25.00")
    assert (row["min_floor"], row["max_floor"]) == (1, 2)
