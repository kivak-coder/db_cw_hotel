from datetime import date
from decimal import Decimal
from pathlib import Path
from fastapi import APIRouter
from pydantic import BaseModel, Field
from sqlalchemy import text

from .crud import Db

router = APIRouter(prefix="/reports", tags=["Reports"])
queries_dir = Path(__file__).resolve().parents[2] / "db" / "queries"
room_type_performance = text(
    (queries_dir / "analytics1.sql").read_text(encoding="utf-8")
)
monthly_occupancy = text("""
    SELECT month, room_type_id, room_type_name,
           booked_room_nights, total_room_nights,
           occupancy_percent, change_from_previous_month_pp
    FROM public.mv_monthly_occupancy
    ORDER BY month, room_type_id
""")


class RoomTypePerformanceRow(BaseModel):
    room_type_name: str = Field(validation_alias="Тип номера")
    booking_count: int = Field(validation_alias="Кол-во бронирований")
    total_booked_value: Decimal = Field(
        validation_alias="Общая выручка (руб.)"
    )
    average_booked_room_price: Decimal = Field(
        validation_alias="Средний чек (руб.)"
    )
    booked_value_share_percent: Decimal = Field(
        validation_alias="Доля в общей выручке (%)"
    )
    rank: int = Field(validation_alias="Ранг")


class MonthlyOccupancyRow(BaseModel):
    month: date
    room_type_id: int
    room_type_name: str
    booked_room_nights: int
    total_room_nights: int
    occupancy_percent: Decimal
    change_from_previous_month_pp: Decimal | None


@router.get(
    "/room-type-performance",
    response_model=list[RoomTypePerformanceRow],
    summary="Стоимость бронирований по типам номеров"
)
def get_room_type_performance(db: Db):
    return db.execute(room_type_performance).mappings().all()


@router.get(
    "/monthly-occupancy",
    response_model=list[MonthlyOccupancyRow],
    summary="Месячная загрузка по типам номеров",
    description="Данные на момент последнего обновления сводки",
)
def get_monthly_occupancy(db: Db):
    return db.execute(monthly_occupancy).mappings().all()
