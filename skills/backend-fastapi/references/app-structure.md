# App Structure

Use this default layout when a FastAPI backend does not already have a better pattern:

```text
backend/
├── app/
│   ├── main.py
│   ├── settings.py
│   ├── api/
│   │   ├── deps.py
│   │   └── v1/
│   ├── services/
│   ├── db/
│   │   ├── session.py
│   │   └── models.py
│   ├── schemas/
│   ├── middleware/
│   └── utils/
├── alembic/
├── tests/
└── pyproject.toml
```

Rules:

- `main.py` owns app creation, middleware, router inclusion, and lifespan startup.
- `settings.py` owns typed settings and env-file policy.
- `api/` owns HTTP transport only: request parsing, response shaping, and dependency wiring.
- `services/` owns business logic and orchestration.
- `db/` owns engine, sessions, and ORM models.
- `schemas/` owns Pydantic request and response models.
- `tests/` should include fast unit tests for settings and dependency behavior before larger integration tests.

Avoid:

- Putting DB queries directly in many route handlers.
- Reading environment variables ad hoc throughout the codebase.
- Mixing transport, business logic, and persistence in one file.
