from fastapi import FastAPI
from fastapi.responses import RedirectResponse
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from .errors import handle_database_error
from .routers import bookings, cleanings, clients, rooms, staff, reports
from .routers.crud import Db


app = FastAPI(title="Hotel API")
app.add_exception_handler(DBAPIError, handle_database_error)

app.include_router(clients.router)
app.include_router(rooms.room_types_router)
app.include_router(rooms.router)
app.include_router(staff.router)
app.include_router(cleanings.router)
app.include_router(bookings.router)
app.include_router(reports.router)


@app.get("/", include_in_schema=False)
def open_docs() -> RedirectResponse:
    return RedirectResponse(url="/docs")


@app.get("/status/db")
def get_database_status(db: Db) -> dict[str, str]:
    db.execute(text("SELECT 1"))
    return {"status": "ok"}
