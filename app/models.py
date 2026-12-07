from __future__ import annotations

from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import Boolean, Date, DateTime, ForeignKey, Numeric, Text, text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db import Base


class Client(Base):
    __tablename__ = "clients"

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(Text)
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    phone: Mapped[str | None] = mapped_column(Text)
    passport: Mapped[str | None] = mapped_column(Text)

    bookings: Mapped[list[Booking]] = relationship(
        back_populates="client", passive_deletes="all"
    )


class RoomType(Base):
    __tablename__ = "room_types"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(Text)
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    capacity: Mapped[int]
    description: Mapped[str | None] = mapped_column(Text)

    rooms: Mapped[list[Room]] = relationship(
        back_populates="room_type", passive_deletes="all"
    )


class Room(Base):
    __tablename__ = "rooms"

    id: Mapped[int] = mapped_column(primary_key=True)
    room_number: Mapped[int]
    floor: Mapped[int]
    area: Mapped[Decimal] = mapped_column(Numeric(6, 2))
    room_type_id: Mapped[int] = mapped_column(
        ForeignKey("room_types.id", ondelete="RESTRICT")
    )
    status: Mapped[str] = mapped_column(Text,
                                        server_default=text("'available'"))
    is_season_price: Mapped[bool] = mapped_column(
        Boolean, server_default=text("false")
    )

    room_type: Mapped[RoomType] = relationship(back_populates="rooms")
    booking_rooms: Mapped[list[BookingRoom]] = relationship(
        back_populates="room", passive_deletes="all"
    )
    cleanings: Mapped[list[Cleaning]] = relationship(
        back_populates="room", passive_deletes="all"
    )
    season_prices: Mapped[list[SeasonPrice]] = relationship(
        back_populates="room", passive_deletes="all"
    )


class Staff(Base):
    __tablename__ = "staff"

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(Text)
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    phone: Mapped[str | None] = mapped_column(Text)
    passport: Mapped[str | None] = mapped_column(Text)
    position: Mapped[str] = mapped_column(Text)
    salary: Mapped[Decimal] = mapped_column(Numeric(10, 2))

    shifts: Mapped[list[Shift]] = relationship(
        back_populates="staff", passive_deletes="all"
    )
    cleanings: Mapped[list[Cleaning]] = relationship(
        back_populates="staff", passive_deletes="all"
    )


class Shift(Base):
    __tablename__ = "shifts"

    id: Mapped[int] = mapped_column(primary_key=True)
    staff_id: Mapped[int] = mapped_column(
        ForeignKey("staff.id", ondelete="CASCADE")
    )
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    end_time: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    staff: Mapped[Staff] = relationship(back_populates="shifts")


class Booking(Base):
    __tablename__ = "bookings"

    id: Mapped[int] = mapped_column(primary_key=True)
    client_id: Mapped[int] = mapped_column(
        ForeignKey("clients.id", ondelete="RESTRICT")
    )
    check_in_date: Mapped[date] = mapped_column(Date)
    check_out_date: Mapped[date] = mapped_column(Date)
    status: Mapped[str] = mapped_column(Text, server_default=text("'pending'"))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=text("now()")
    )

    client: Mapped[Client] = relationship(back_populates="bookings")
    booking_rooms: Mapped[list[BookingRoom]] = relationship(
        back_populates="booking", passive_deletes="all"
    )


class BookingRoom(Base):
    __tablename__ = "booking_rooms"

    booking_id: Mapped[int] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), primary_key=True
    )
    room_id: Mapped[int] = mapped_column(
        ForeignKey("rooms.id", ondelete="RESTRICT"), primary_key=True
    )
    price_at_booking: Mapped[Decimal] = mapped_column(Numeric(10, 2))

    booking: Mapped[Booking] = relationship(back_populates="booking_rooms")
    room: Mapped[Room] = relationship(back_populates="booking_rooms")


class Cleaning(Base):
    __tablename__ = "cleanings"

    id: Mapped[int] = mapped_column(primary_key=True)
    room_id: Mapped[int] = mapped_column(
        ForeignKey("rooms.id", ondelete="CASCADE")
    )
    staff_id: Mapped[int | None] = mapped_column(
        ForeignKey("staff.id", ondelete="SET NULL")
    )
    scheduled_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(Text,
                                        server_default=text("'scheduled'"))

    room: Mapped[Room] = relationship(back_populates="cleanings")
    staff: Mapped[Staff | None] = relationship(back_populates="cleanings")


class SeasonPrice(Base):
    __tablename__ = "season_prices"

    id: Mapped[int] = mapped_column(primary_key=True)
    room_id: Mapped[int] = mapped_column(
        ForeignKey("rooms.id", ondelete="RESTRICT")
    )
    price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    start_date: Mapped[date] = mapped_column(Date)
    end_date: Mapped[date] = mapped_column(Date)

    room: Mapped[Room] = relationship(back_populates="season_prices")
