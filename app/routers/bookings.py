from typing import Literal
from datetime import datetime, timezone

from fastapi import APIRouter, Response, HTTPException
from sqlalchemy import delete, insert, select, update
from sqlalchemy.orm import selectinload

from ..models import Booking, BookingRoom, Cleaning
from ..shemas import BookingCreate, BookingPatch, BookingRead
from ..shemas import BookingStatus, BookingWrite, PositiveInt
from .crud import Db, PageLimit, PageOffset, require_row

router = APIRouter(prefix="/bookings", tags=["Bookings"])


def get_booking_with_rooms(booking_id: int, db: Db):
    statement = (
        select(Booking)
        .where(Booking.id == booking_id)
        .options(selectinload(Booking.booking_rooms))
    )
    return require_row(db.scalar(statement))


@router.get("", response_model=list[BookingRead])
def list_bookings(
    db: Db,
    limit: PageLimit = 20,
    offset: PageOffset = 0,
    client_id: PositiveInt | None = None,
    status: BookingStatus | None = None,
    sort: Literal["id", "check_in_date", "created_at"] = "id",
    descending: bool = False,
):
    sort_columns = {
        "id": Booking.id,
        "check_in_date": Booking.check_in_date,
        "created_at": Booking.created_at,
    }
    column = sort_columns[sort]
    ordering = column.desc() if descending else column.asc()

    statement = select(Booking).options(selectinload(Booking.booking_rooms))
    if client_id is not None:
        statement = statement.where(Booking.client_id == client_id)
    if status is not None:
        statement = statement.where(Booking.status == status)

    statement = statement.order_by(
        ordering, Booking.id).limit(limit).offset(offset)
    return db.scalars(statement).all()


@router.get("/{booking_id}", response_model=BookingRead)
def get_booking(booking_id: PositiveInt, db: Db):
    return get_booking_with_rooms(booking_id, db)


@router.post("", response_model=BookingRead, status_code=201)
def create_booking(body: BookingCreate, db: Db):
    with db.begin():
        booking = Booking(**body.model_dump(exclude={"rooms"}))
        booking.booking_rooms = [
            BookingRoom(**room.model_dump()) for room in body.rooms
        ]
        db.add(booking)
        db.flush()
        return BookingRead.model_validate(booking)


def update_booking(booking_id: int, changes: dict, db: Db) -> BookingRead:
    rooms = changes.pop("rooms", None)
    check_in_after_replacing_rooms = rooms is not None and changes.get("status") == "checked_in"
    if check_in_after_replacing_rooms:
        changes.pop("status")

    if changes:
        statement = (
            update(Booking)
            .where(Booking.id == booking_id)
            .values(**changes)
            .returning(Booking.id)
        )
    else:
        statement = (
            select(Booking.id)
            .where(Booking.id == booking_id)
            .with_for_update()
        )

    with db.begin():
        if changes.get("status") == "checked_out":
            current_status = require_row(db.scalar(
                select(Booking.status).where(Booking.id == booking_id).with_for_update()
            ))
            if current_status != "checked_out":
                raise HTTPException(
                    status_code=409,
                    detail="Для выезда используйте POST /bookings/{booking_id}/check-out",
                )

        require_row(db.scalar(statement))
        if rooms is not None:
            db.execute(delete(BookingRoom).where(
                BookingRoom.booking_id == booking_id))
            db.execute(
                insert(BookingRoom),
                [{"booking_id": booking_id, **room} for room in rooms],
            )
        if check_in_after_replacing_rooms:
            db.execute(
                update(Booking).where(Booking.id == booking_id).values(status="checked_in")
            )
        return BookingRead.model_validate(
            get_booking_with_rooms(booking_id, db))


@router.put("/{booking_id}", response_model=BookingRead)
def replace_booking(booking_id: PositiveInt, body: BookingWrite, db: Db):
    return update_booking(booking_id, body.model_dump(), db)


@router.patch("/{booking_id}", response_model=BookingRead)
def patch_booking(booking_id: PositiveInt, body: BookingPatch, db: Db):
    return update_booking(booking_id, body.model_dump(exclude_unset=True), db)


@router.delete("/{booking_id}", status_code=204)
def delete_booking(booking_id: PositiveInt, db: Db) -> Response:
    statement = (delete(Booking)
                 .where(Booking.id == booking_id).returning(Booking.id))
    with db.begin():
        require_row(db.scalar(statement))
    return Response(status_code=204)


@router.post("/{booking_id}/check-out", response_model=BookingRead)
def check_out_booking(booking_id: PositiveInt, db: Db) -> BookingRead:
    with db.begin():
        statement = (
            select(Booking)
            .where(Booking.id == booking_id)
            .options(selectinload(Booking.booking_rooms))
            .with_for_update()
        )
        booking = require_row(db.scalar(statement))

        if booking.status != "checked_in":
            raise HTTPException(
                status_code=409,
                detail="Оформить выезд можно только после заселения",
            )

        room_ids = [item.room_id for item in booking.booking_rooms]
        if not room_ids:
            raise HTTPException(
                status_code=409,
                detail="В бронировании нет номеров",
            )

        booking.status = "checked_out"
        db.flush()

        scheduled_at = datetime.now(timezone.utc)
        db.add_all(
            Cleaning(
                room_id=room_id,
                scheduled_at=scheduled_at,
                status="scheduled",
            )
            for room_id in room_ids
        )
        db.flush()

        return BookingRead.model_validate(booking)
