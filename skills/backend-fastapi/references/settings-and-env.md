# Settings And Env

Default pattern:

- Use `pydantic-settings` with a cached `get_settings()`.
- Resolve the env file from an explicit environment selector such as `APP_ENV`.
- Fail loudly when `APP_ENV` is missing, blank after trimming, or unknown.

Recommended convention:

- `local`, `development`, `dev`, `staging` -> `.env.local`
- `production`, `prod` -> `.env`
- `test` -> `.env.test` if the repo uses one

Commit:

- `.env.example`

Do not commit:

- `.env`
- `.env.local`
- `.env.test`

Recommended fields in `.env.example`:

```dotenv
APP_ENV=local
DATABASE_URL=<your-database-url>
JWT_SECRET=replace-me
ALLOWED_ORIGINS=http://localhost:3000
LOG_LEVEL=INFO
```

Recommended behavior:

- Startup should reject missing critical secrets in non-test environments.
- Startup should reject obvious environment-to-resource mismatches when that check is stable and cheap.
- Error messages should tell the operator exactly how to fix the issue.

Example shape:

```python
import os
from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


def resolve_env_file() -> str:
    env = os.environ.get("APP_ENV", "").strip().lower()
    if env in {"local", "development", "dev", "staging"}:
        return ".env.local"
    if env == "test":
        return ".env.test"
    if env in {"production", "prod"}:
        return ".env"
    raise RuntimeError("APP_ENV is required and must be one of: local, staging, production, test")


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=resolve_env_file(),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "local"
    database_url: str = Field(default="postgresql://app:app@localhost:5432/app")
    jwt_secret: str = Field(min_length=16)
    allowed_origins: str = "http://localhost:3000"
    log_level: str = "INFO"


@lru_cache
def get_settings() -> Settings:
    return Settings()
```

Notes:

- `.env` is production fallback only. In many production deployments, real env vars will be injected directly.
- Using `.env.local` for staging is acceptable only when staging intentionally shares non-production resources. If staging needs stronger isolation, split it later into its own file and resources.
