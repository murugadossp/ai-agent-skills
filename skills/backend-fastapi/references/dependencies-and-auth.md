# Dependencies And Auth

Use FastAPI `Depends` for:

- settings access
- DB session access
- current user resolution
- optional auth resolution
- role or admin gates

Pattern:

```python
from fastapi import Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.settings import Settings, get_settings


def get_settings_dep() -> Settings:
    return get_settings()


def get_current_user(
    settings: Settings = Depends(get_settings_dep),
    db: Session = Depends(get_db),
):
    ...


def require_admin(user = Depends(get_current_user)) -> None:
    if not user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin role required",
        )
```

Rules:

- Provide both required-auth and optional-auth dependencies when the API has public and authenticated branches.
- Raise `401` for missing or invalid credentials.
- Raise `403` for authenticated users lacking required roles.
- Keep token parsing and user lookup inside dependencies or dedicated auth utilities, not in route handlers.
- If middleware needs identity metadata, set `request.state` from the dependency after auth resolves.

Keep auth generic in this skill:

- bearer tokens
- local JWT
- external identity provider integration when the repo already uses one

Do not assume Firebase unless the target repo already does.
