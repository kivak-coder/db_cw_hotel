from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, ClassVar, Literal, Self

from pydantic import (
    AwareDatetime,
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
    model_validator,
)


PositiveInt = Annotated[int, Field(gt=0, le=2_147_483_647)]
Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]
Phone = Annotated[str, StringConstraints(pattern=r"^\+?[0-9]{10,15}$")]
Passport = Annotated[str, StringConstraints(pattern=r"^[0-9]{10}$")]
Money = Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=2)]
Area = Annotated[Decimal, Field(gt=0, max_digits=6, decimal_places=2)]

RoomStatus = Literal["available", "occupied", "cleaning", "maintenance"]
CleaningStatus = Literal["scheduled", "in_progress", "done", "cancelled"]
BookingStatus = Literal[
    "pending", "confirmed", "checked_in", "checked_out", "cancelled"
]


class InputSchema(BaseModel):
    model_config = ConfigDict(extra="forbid")


class OutputSchema(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class ClientWrite(InputSchema):
    email: EmailStr
    first_name: Name
    last_name: Name
    phone: Phone | None = None
    passport: Passport | None = None


class PatchSchema(InputSchema):
    nullable_fields: ClassVar[frozenset[str]] = frozenset()

    @model_validator(mode="after")
    def validate_changes(self) -> Self:
        if not self.model_fields_set:
            raise ValueError("Укажите хотя бы одно поле для изменения")

        for field in self.model_fields_set - self.nullable_fields:
            if getattr(self, field) is None:
                raise ValueError(f"Поле {field} не может быть null")

        return self


class ClientPatch(PatchSchema):
    model_config = ConfigDict(
        json_schema_extra={"examples": [{"first_name": "Анна"}]}
    )
    nullable_fields = frozenset({"phone", "passport"})

    email: EmailStr | None = None
    first_name: Name | None = None
    last_name: Name | None = None
    phone: Phone | None = None
    passport: Passport | None = None


class ClientRead(OutputSchema):
    id: int
    email: str
    first_name: str
    last_name: str
    phone: str | None


class StaffWrite(ClientWrite):
    position: Name
    salary: Money


class StaffPatch(ClientPatch):
    model_config = ConfigDict(json_schema_extra={"examples": [{"salary": "65000.00"}]})

    position: Name | None = None
    salary: Money | None = None


class StaffRead(ClientRead):
    position: str
    salary: Decimal


class RoomTypeWrite(InputSchema):
    name: Name
    price: Money
    capacity: PositiveInt
    description: str | None = None


class RoomTypePatch(PatchSchema):
    nullable_fields = frozenset({"description"})

    name: Name | None = None
    price: Money | None = None
    capacity: PositiveInt | None = None
    description: str | None = None


class RoomTypeRead(OutputSchema):
    id: int
    name: str
    price: Decimal
    capacity: int
    description: str | None


class RoomWrite(InputSchema):
    room_number: PositiveInt
    floor: PositiveInt
    area: Area
    room_type_id: PositiveInt
    status: RoomStatus


class RoomPatch(PatchSchema):
    model_config = ConfigDict(json_schema_extra={"examples": [{"status": "maintenance"}]})

    room_number: PositiveInt | None = None
    floor: PositiveInt | None = None
    area: Area | None = None
    room_type_id: PositiveInt | None = None
    status: RoomStatus | None = None


class RoomRead(OutputSchema):
    id: int
    room_number: int
    floor: int
    area: Decimal
    room_type_id: int
    status: RoomStatus
    is_season_price: bool


class CleaningWrite(InputSchema):
    room_id: PositiveInt
    staff_id: PositiveInt | None = None
    scheduled_at: AwareDatetime
    status: CleaningStatus


class CleaningPatch(PatchSchema):
    nullable_fields = frozenset({"staff_id"})

    room_id: PositiveInt | None = None
    staff_id: PositiveInt | None = None
    scheduled_at: AwareDatetime | None = None
    status: CleaningStatus | None = None


class CleaningRead(OutputSchema):
    id: int
    room_id: int
    staff_id: int | None
    scheduled_at: datetime
    status: CleaningStatus


class BookingRoomWrite(InputSchema):
    room_id: PositiveInt
    price_at_booking: Money


class BookingRoomRead(OutputSchema):
    room_id: int
    price_at_booking: Decimal


def validate_unique_rooms(rooms: list[BookingRoomWrite]) -> list[BookingRoomWrite]:
    if len({room.room_id for room in rooms}) != len(rooms):
        raise ValueError("Один номер нельзя указать в бронировании дважды")
    return rooms


BookingRooms = Annotated[
    list[BookingRoomWrite], Field(min_length=1), AfterValidator(validate_unique_rooms)
]


class BookingWrite(InputSchema):
    client_id: PositiveInt
    check_in_date: date
    check_out_date: date
    status: BookingStatus
    rooms: BookingRooms

    @model_validator(mode="after")
    def validate_booking(self) -> Self:
        if self.check_out_date <= self.check_in_date:
            raise ValueError("Дата выезда должна быть позже даты заезда")

        return self


class BookingCreate(BookingWrite):
    status: Literal["pending"] = "pending"


class BookingPatch(PatchSchema):
    model_config = ConfigDict(json_schema_extra={"examples": [{"status": "confirmed"}]})

    client_id: PositiveInt | None = None
    check_in_date: date | None = None
    check_out_date: date | None = None
    status: BookingStatus | None = None
    rooms: BookingRooms | None = None


class BookingRead(OutputSchema):
    id: int
    client_id: int
    check_in_date: date
    check_out_date: date
    status: BookingStatus
    created_at: datetime
    rooms: list[BookingRoomRead] = Field(validation_alias="booking_rooms")
