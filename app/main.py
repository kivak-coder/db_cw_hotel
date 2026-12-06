from typing import Annotated
from fastapi import Depends, FastAPI, HTTPException, Query
from fastapi.responses import RedirectResponse
from sqlalchemy import select, text
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, load_only

from .db import get_db
from .models import Client
from .shemas import ClientRead


app = FastAPI(title='Hotel API')
DataBaseSession = Annotated[Session, Depends(get_db)]


@app.get("/", include_in_schema=False)
def open_docs() -> RedirectResponse:
    return RedirectResponse(url="/docs")


@app.get("/status/db")
def get_database_status(db: DataBaseSession):
    try:
        db.execute(text("SELECT 1"))
    except OperationalError as error:
        raise HTTPException(
            status_code=503, detail="БД недоступна"
        ) from error
    return {"status": "ok"}


@app.get("/clients", response_model=list[ClientRead])
def list_clients(
    db: DataBaseSession,
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
    offset: Annotated[int, Query(ge=0)] = 0,
):
    statement = (
        select(Client)
        .options(
            load_only(Client.id, Client.email, Client.first_name, Client.last_name, Client.phone)
        )
        .order_by(Client.id)
        .limit(limit)
        .offset(offset)
    )
    try: 
        return list(db.scalars(statement))
    except OperationalError as error:
        raise HTTPException(
            status_code=503, detail="БД недоступна"
        ) from error
