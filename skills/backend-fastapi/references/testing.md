# Testing

Start with small tests that protect architecture decisions.

Priority tests:

1. Env resolution tests
2. Startup or route existence smoke tests
3. Dependency behavior tests for auth and authorization
4. Service-level tests for business rules
5. Integration tests for critical API flows

Recommended env tests:

- missing `APP_ENV` raises
- blank `APP_ENV` raises
- known local values resolve to `.env.local`
- production resolves to `.env`
- test resolves to `.env.test`
- unknown values raise

Recommended minimal smoke test:

```python
from app.main import app


def test_health_route_exists() -> None:
    paths = {getattr(route, "path", "") for route in app.routes}
    assert "/health" in paths
```

Recommended test bootstrap:

```python
import os

os.environ.setdefault("APP_ENV", "test")
os.environ.setdefault("JWT_SECRET", "test-jwt-secret-at-least-32-chars")
os.environ.setdefault("DATABASE_URL", "postgresql://app:app@localhost:5432/app")
```

Guidance:

- Keep settings tests isolated from real infrastructure.
- Avoid heavy lifespan side effects in the smallest tests when a route-presence assertion is enough.
- For endpoint tests, override dependencies instead of reaching real auth or external services when possible.
- Add DB integration tests only where transaction behavior or query correctness matters.
