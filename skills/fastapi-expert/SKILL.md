---
name: fastapi-expert
description: Use when building high-performance async Python APIs with FastAPI and Pydantic V2. Invoke to create REST endpoints, define Pydantic models, implement authentication flows, set up async SQLAlchemy database operations, add JWT authentication, build WebSocket endpoints, or generate OpenAPI documentation.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: fastapi-expert

Build async, type-safe REST and WebSocket APIs with FastAPI, Pydantic V2 validation, async SQLAlchemy, and OpenAPI documentation.

## Prerequisites

- Python 3.11+ project using FastAPI and Pydantic V2.
- `pytest`, `pytest-asyncio`, and `httpx` when executing async endpoint tests.

## Procedure

1. **Analyze requirements** — Identify endpoints, request/response data models, database access patterns, and authentication/authorization needs.
2. **Design schemas** — Define Pydantic V2 `BaseModel` schemas (`ConfigDict`, `field_validator`, `model_validator`) separating input payloads from response models.
3. **Implement** — Write async route handlers with `Annotated` dependency injection and non-blocking database/I/O calls.
4. **Secure** — Configure authentication (JWT/OAuth2), authorization checks, CORS, and rate limiting.
5. **Test** — Write async tests with `pytest` and `httpx.AsyncClient`; run `pytest` after each endpoint group and verify generated OpenAPI schemas at `/docs`.

> **Checkpoint after each step:** Confirm schemas validate edge cases, endpoints return accurate HTTP status codes, and `/docs` reflects the intended API contract.

### Examples

#### Schema, Router, and Async CRUD

```python
# schemas.py
from pydantic import BaseModel, ConfigDict, EmailStr, field_validator

class UserCreate(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    email: EmailStr
    password: str
    name: str | None = None

    @field_validator("password")
    @classmethod
    def password_strength(cls, v: str) -> str:
        if len(v) < 8:
            raise ValueError("Password must be at least 8 characters")
        return v

class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: EmailStr
    name: str | None = None
```

```python
# routers/users.py
from typing import Annotated
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.schemas import UserCreate, UserResponse
from app import crud

router = APIRouter(prefix="/users", tags=["users"])

DbDep = Annotated[AsyncSession, Depends(get_db)]

@router.post("/", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
async def create_user(payload: UserCreate, db: DbDep) -> UserResponse:
    existing = await crud.get_user_by_email(db, payload.email)
    if existing:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Email already registered")
    return await crud.create_user(db, payload)
```

```python
# crud.py
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.models import User
from app.schemas import UserCreate
from app.security import hash_password

async def get_user_by_email(db: AsyncSession, email: str) -> User | None:
    result = await db.execute(select(User).where(User.email == email))
    return result.scalar_one_or_none()

async def create_user(db: AsyncSession, payload: UserCreate) -> User:
    user = User(email=payload.email, hashed_password=hash_password(payload.password), name=payload.name)
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user
```

#### JWT Authentication Dependency

```python
# security.py
from datetime import datetime, timedelta, timezone
import os
from typing import Annotated
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
import jwt
from jwt.exceptions import InvalidTokenError

SECRET_KEY = os.environ["JWT_SECRET"]
ALGORITHM = "HS256"
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/token")

def create_access_token(subject: str, expires_delta: timedelta = timedelta(minutes=30)) -> str:
    payload = {"sub": subject, "exp": datetime.now(timezone.utc) + expires_delta}
    return jwt.encode(payload, SECRET_KEY, algorithm=ALGORITHM)

async def get_current_user(token: Annotated[str, Depends(oauth2_scheme)]) -> str:
    try:
        data = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        subject: str | None = data.get("sub")
        if subject is None:
            raise ValueError
        return subject
    except (InvalidTokenError, ValueError):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials")

CurrentUser = Annotated[str, Depends(get_current_user)]
```

## Reference Guide

Load detailed guidance based on context:

| Topic            | Reference                             | Load When                                    |
| ---------------- | ------------------------------------- | -------------------------------------------- |
| Pydantic V2      | `references/pydantic-v2.md`           | Creating schemas, validation, `model_config` |
| SQLAlchemy       | `references/async-sqlalchemy.md`      | Async database, models, CRUD operations      |
| Endpoints        | `references/endpoints-routing.md`     | `APIRouter`, dependencies, routing           |
| Authentication   | `references/authentication.md`        | JWT, OAuth2, `get_current_user`              |
| Testing          | `references/testing-async.md`         | `pytest-asyncio`, `httpx`, fixtures          |
| Django Migration | `references/migration-from-django.md` | Migrating from Django/DRF to FastAPI         |

## Rules

### Must Do

- Use explicit type annotations everywhere.
- Use Pydantic V2 APIs (`ConfigDict`, `field_validator`, `model_validator`, `model_dump`).
- Use `Annotated[T, Depends(...)]` for dependency injection.
- Use `async`/`await` for all database and network I/O operations.
- Use `X | None` union syntax instead of `Optional[X]`.
- Return explicit, accurate HTTP status codes and response models.
- Document endpoints with OpenAPI metadata (`summary`, `responses`, `tags`).

### Must Not Do

- Run blocking synchronous database or HTTP calls inside `async def` endpoints.
- Bypass Pydantic request or response validation.
- Store plaintext passwords or expose password hashes/secrets in responses.
- Use deprecated Pydantic V1 syntax (`@validator`, `class Config`, `.dict()`).
- Hardcode secrets or environment-specific configuration values.

## Output

1. Pydantic V2 schema module.
2. FastAPI router/endpoint implementation with dependency injection.
3. Async data-access / CRUD layer if persistence is involved.
4. Async `pytest` test cases and a brief summary of key design choices.
