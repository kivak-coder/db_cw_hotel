from typing import Annotated
from fastapi import APIRouter, Depends, HTTPException, Query, Response
from sqlalchemy import String, cast, delete, insert, or_, select, update
from sqlalchemy.orm import Session
from ..db import get_db
from ..shemas import PositiveInt

Db = Annotated[Session, Depends(get_db)]
PageLimit = Annotated[int, Query(ge=1, le=100)]
PageOffset = Annotated[int, Query(ge=0)]


def require_row(row):
    if row is None:
        raise HTTPException(status_code=404, detail="Запись не найдена")
    return row


def make_crud_router(
        prefix,
        tag,
        model,
        write_schema,
        read_schema,
        *,
        patch_schema,
        search_fields
):
    router = APIRouter(prefix=prefix, tags=[tag])
    table = model.__table__
    columns = {name: table.c[name] for name in read_schema.model_fields}
    response_columns = tuple(columns.values())
    search_columns = [cast(table.c[name], String) for name in search_fields]

    @router.get("", response_model=list[read_schema])
    def list_items(
        db: Db,
        limit: PageLimit = 20,
        offset: PageOffset = 0,
        q: Annotated[str | None, Query(min_length=1, max_length=100)] = None,
        sort: str = "id",
        descending: bool = False
    ):
        if sort not in columns:
            raise HTTPException(
                status_code=422,
                detail=f"Допустимые поля сортировки: {', '.join(columns)}",
            )

        sort_column = columns[sort]
        ordering = sort_column.desc() if descending else sort_column.asc()
        statement = select(*response_columns)

        if q is not None:
            statement = statement.where(
                or_(*(column.icontains(q, autoescape=True)
                      for column in search_columns))
            )
        statement = (statement.order_by(ordering, table.c.id)
                     .limit(limit).offset(offset))
        return db.execute(statement).mappings().all()

    @router.get("/{item_id}", response_model=read_schema)
    def get_item(item_id: PositiveInt, db: Db):
        statement = select(*response_columns).where(table.c.id == item_id)
        return require_row(db.execute(statement).mappings().one_or_none())

    @router.post("", response_model=read_schema, status_code=201)
    def create_item(body: write_schema, db: Db):  # pyright: ignore[reportInvalidTypeForm]
        statement = (insert(table)
                     .values(**body.model_dump())
                     .returning(*response_columns))
        with db.begin():
            return db.execute(statement).mappings().one()

    def update_item(item_id: int, changes: dict, db: Session):
        statement = (
            update(table)
            .where(table.c.id == item_id)
            .values(**changes)
            .returning(*response_columns)
        )
        with db.begin():
            return require_row(db.execute(statement).mappings().one_or_none())

    @router.put("/{item_id}", response_model=read_schema)
    def replace_item(item_id: PositiveInt, body: write_schema, db: Db):  # pyright: ignore[reportInvalidTypeForm]
        return update_item(item_id, body.model_dump(), db)

    @router.patch("/{item_id}", response_model=read_schema)
    def patch_item(item_id: PositiveInt, body: patch_schema, db: Db):  # pyright: ignore[reportInvalidTypeForm]
        return update_item(item_id, body.model_dump(exclude_unset=True), db)

    @router.delete("/{item_id}", status_code=204)
    def delete_item(item_id: PositiveInt, db: Db):
        statement = (delete(table)
                     .where(table.c.id == item_id)
                     .returning(table.c.id))
        with db.begin():
            require_row(db.scalar(statement))
        return Response(status_code=204)

    return router

