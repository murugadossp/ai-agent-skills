# Database And SQLAlchemy

Use a single engine initializer plus a session factory dependency.

Recommended shape:

```python
from collections.abc import Generator

from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.settings import get_settings

_engine = None
_SessionLocal = None


def init_db() -> None:
    global _engine, _SessionLocal
    settings = get_settings()
    _engine = create_engine(
        settings.database_url,
        pool_pre_ping=True,
        pool_recycle=270,
    )
    _SessionLocal = sessionmaker(
        autocommit=False,
        autoflush=False,
        bind=_engine,
    )


def get_db() -> Generator[Session, None, None]:
    global _SessionLocal
    if _SessionLocal is None:
        init_db()
    db = _SessionLocal()
    try:
        yield db
    finally:
        db.close()
```

Rules:

- Initialize the engine during app startup or on first access, but keep the path explicit.
- Use one request-scoped DB session dependency.
- Commit in service boundaries where ownership is clear.
- Use Alembic for schema changes. Do not hand-edit production tables.
- Prefer `pool_pre_ping=True` for long-lived backend processes.

Recommended service boundary:

- Routers call service functions with `db: Session`.
- Services perform queries, write operations, and transaction decisions.
- Reusable query helpers may live near the service or model layer, but avoid spreading commits across many helper functions.
