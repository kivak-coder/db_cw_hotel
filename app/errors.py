import logging

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import DBAPIError, OperationalError


logger = logging.getLogger(__name__)

DATABASE_ERRORS = {
    "23505": (409, "Запись с таким уникальным значением уже существует"),
    "23503": (409,
              "Связанная запись отсутствует или используется другими данными"),
    "23P01": (409, "Запись конфликтует с существующими данными"),
    "23502": (422, "Обязательное поле не заполнено"),
    "23514": (422, "Данные нарушают ограничение базы"),
    "22003": (422, "Число выходит за допустимый диапазон"),
    "40001": (409, "Данные изменились параллельно. Повторите запрос"),
    "40P01": (409, "Возник конфликт транзакций. Повторите запрос"),
    "P1001": (409, "Недопустимый переход статуса бронирования"),
    "P1002": (409, "Номер уже забронирован на выбранные даты"),
}


async def handle_database_error(
    request: Request,
    error: Exception,
) -> JSONResponse:
    if not isinstance(error, DBAPIError):
        raise error

    sqlstate = getattr(error.orig, "sqlstate", None)

    if sqlstate in DATABASE_ERRORS:
        status_code, detail = DATABASE_ERRORS[sqlstate]
    elif isinstance(error, OperationalError):
        status_code, detail = 503, "База данных недоступна"
    else:
        status_code, detail = 500, "Ошибка при работе с БД"

    if status_code >= 500:
        logger.error(
            "Database error: method=%s sqlstate=%s driver_error=%s",
            request.method,
            sqlstate,
            type(error.orig).__name__,
        )

    return JSONResponse(status_code=status_code, content={"detail": detail})
