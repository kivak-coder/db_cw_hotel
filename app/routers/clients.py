from ..models import Client
from ..shemas import ClientPatch, ClientRead, ClientWrite
from .crud import make_crud_router

router = make_crud_router(
    "/clients", "Clients", Client, ClientWrite, ClientRead,
    patch_schema=ClientPatch,
    search_fields=("first_name", "last_name", "email"),
)
