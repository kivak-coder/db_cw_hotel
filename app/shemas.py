from typing import Annotated

from pydantic import BaseModel, ConfigDict, EmailStr, StringConstraints


Name = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1)
]
Phone = Annotated[
    str, StringConstraints(pattern=r"^\+?[0-9]{10,15}$")
]
Passport = Annotated[
    str, StringConstraints(pattern=r"^[0-9]{10}$")
]


class ClientCreate(BaseModel):
    email: EmailStr
    first_name: Name
    last_name: Name
    phone: Phone | None = None
    passport: Passport | None = None


class ClientRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str
    first_name: str
    last_name: str
    phone: str | None
