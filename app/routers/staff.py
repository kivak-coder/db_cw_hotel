from ..models import Staff
from ..shemas import StaffPatch, StaffRead, StaffWrite
from .crud import make_crud_router

router = make_crud_router(
    "/staff", "Staff", Staff, StaffWrite, StaffRead,
    patch_schema=StaffPatch,
    search_fields=("first_name", "last_name", "position", "email"),
)
