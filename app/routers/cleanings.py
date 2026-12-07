from ..models import Cleaning
from ..shemas import CleaningPatch, CleaningRead, CleaningWrite
from .crud import make_crud_router

router = make_crud_router(
    "/cleanings", "Cleanings", Cleaning, CleaningWrite, CleaningRead,
    patch_schema=CleaningPatch,
    search_fields=("status",),
)
