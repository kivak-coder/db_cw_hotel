from ..models import Room, RoomType
from ..shemas import RoomPatch, RoomRead, RoomTypePatch, RoomTypeRead, RoomTypeWrite, RoomWrite
from .crud import make_crud_router

router = make_crud_router(
    "/rooms", "Rooms", Room, RoomWrite, RoomRead,
    patch_schema=RoomPatch,
    search_fields=("room_number", "status"),
)

room_types_router = make_crud_router(
    "/room_types", "Room Types", RoomType, RoomTypeWrite, RoomTypeRead,
    patch_schema=RoomTypePatch,
    search_fields=("name",),
)
