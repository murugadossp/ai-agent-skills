#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scaffold_fastapi_backend.sh [target_dir] [--skip-bootstrap]

Options:
  --skip-bootstrap  Skip virtualenv and dependency installation.
  -h, --help        Show this help message.
EOF
}

target_dir="."
skip_bootstrap=0
target_dir_set=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --skip-bootstrap)
      skip_bootstrap=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [ "$target_dir_set" -eq 1 ]; then
        echo "error: only one target_dir is supported" >&2
        usage >&2
        exit 1
      fi
      target_dir="$1"
      target_dir_set=1
      shift
      ;;
  esac
done

mkdir -p \
  "$target_dir/app/api/v1" \
  "$target_dir/app/services" \
  "$target_dir/app/db" \
  "$target_dir/app/schemas" \
  "$target_dir/tests" \
  "$target_dir/alembic"

write_if_missing() {
  local path="$1"
  local content="$2"
  if [ -e "$path" ]; then
    echo "skip: $path already exists"
    return 0
  fi
  printf "%s" "$content" > "$path"
  echo "create: $path"
}

ensure_gitignore_entries() {
  local path="$1"
  shift
  local entry

  if [ ! -f "$path" ]; then
    : > "$path"
    echo "create: $path"
  fi

  for entry in "$@"; do
    if ! grep -Fxq "$entry" "$path"; then
      printf "%s\n" "$entry" >> "$path"
      echo "gitignore-add: $entry"
    fi
  done
}

write_if_missing "$target_dir/app/__init__.py" ""
write_if_missing "$target_dir/app/api/__init__.py" ""
write_if_missing "$target_dir/app/api/v1/__init__.py" ""
write_if_missing "$target_dir/app/services/__init__.py" ""
write_if_missing "$target_dir/app/db/__init__.py" ""
write_if_missing "$target_dir/app/schemas/__init__.py" ""

write_if_missing "$target_dir/app/settings.py" 'import os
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
    raise RuntimeError(
        "APP_ENV is required and must be one of: local, staging, production, test"
    )


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=resolve_env_file(),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "local"
    database_url: str = Field(default="")
    jwt_secret: str = Field(default="", min_length=16)
    allowed_origins: str = "http://localhost:3000"
    log_level: str = "INFO"


@lru_cache
def get_settings() -> Settings:
    return Settings()
'

write_if_missing "$target_dir/app/db/session.py" 'from collections.abc import Generator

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
'

write_if_missing "$target_dir/app/api/deps.py" 'from fastapi import Depends
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.settings import Settings, get_settings


def get_settings_dep() -> Settings:
    return get_settings()


def db_session(db: Session = Depends(get_db)) -> Session:
    return db
'

write_if_missing "$target_dir/app/api/v1/health.py" 'from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
'

write_if_missing "$target_dir/app/main.py" 'from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.health import router as health_router
from app.db.session import init_db
from app.settings import get_settings


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


app = FastAPI(title="FastAPI Backend", version="0.1.0", lifespan=lifespan)

settings = get_settings()
origins = [o.strip() for o in settings.allowed_origins.split(",") if o.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins or ["*"],
    allow_credentials=bool(origins),
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health_router)
'

write_if_missing "$target_dir/tests/test_health.py" 'from app.main import app


def test_health_route_exists() -> None:
    paths = {getattr(route, "path", "") for route in app.routes}
    assert "/health" in paths
'

write_if_missing "$target_dir/requirements.txt" 'fastapi>=0.115
uvicorn[standard]>=0.30
sqlalchemy>=2.0
pydantic-settings>=2.4
alembic>=1.13
pytest>=8.0
httpx>=0.27
'

write_if_missing "$target_dir/.env.example" 'APP_ENV=local
DATABASE_URL=<your-database-url>
JWT_SECRET=replace-me-with-at-least-16-characters
ALLOWED_ORIGINS=http://localhost:3000
LOG_LEVEL=INFO
'

ensure_gitignore_entries \
  "$target_dir/.gitignore" \
  ".env" \
  ".env.local" \
  ".env.test" \
  ".venv/" \
  "__pycache__/" \
  "*.pyc"

install_and_run_uv() {
  local dir="$1"
  local python_bin=""
  local -a uv_cmd

  if command -v uv >/dev/null 2>&1; then
    uv_cmd=(uv)
  else
    if command -v python3 >/dev/null 2>&1; then
      python_bin="python3"
    elif command -v python >/dev/null 2>&1; then
      python_bin="python"
    else
      echo "error: python executable not found; cannot install uv" >&2
      exit 1
    fi
    "$python_bin" -m pip install uv
    uv_cmd=("$python_bin" -m uv)
  fi

  (
    cd "$dir"
    "${uv_cmd[@]}" venv .venv
    "${uv_cmd[@]}" pip install -r requirements.txt
  )
}

echo "scaffold complete: $target_dir"
if [ "$skip_bootstrap" -eq 1 ]; then
  echo "bootstrap skipped (--skip-bootstrap)"
else
  echo "bootstrapping python environment..."
  install_and_run_uv "$target_dir"
  echo "bootstrap complete: $target_dir/.venv and requirements installed"
fi
