param(
    [string]$TargetDir = ".",
    [switch]$SkipBootstrap
)

$ErrorActionPreference = "Stop"

function Ensure-Directory {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
        Write-Output "create-dir: $Path"
    }
}

function Write-IfMissing {
    param(
        [string]$Path,
        [string]$Content
    )

    if (Test-Path -LiteralPath $Path) {
        Write-Output "skip: $Path already exists"
        return
    }

    Set-Content -LiteralPath $Path -Value $Content -NoNewline
    Write-Output "create: $Path"
}

function Ensure-GitIgnoreEntries {
    param(
        [string]$Path,
        [string[]]$Entries
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType File -Path $Path | Out-Null
        Write-Output "create: $Path"
    }

    $existingEntries = @(Get-Content -LiteralPath $Path)

    foreach ($entry in $Entries) {
        if ($existingEntries -notcontains $entry) {
            Add-Content -LiteralPath $Path -Value $entry
            Write-Output "gitignore-add: $entry"
            $existingEntries += $entry
        }
    }
}

function Get-PythonCommand {
    if (Get-Command python -ErrorAction SilentlyContinue) {
        return "python"
    }
    if (Get-Command py -ErrorAction SilentlyContinue) {
        return "py"
    }
    throw "python executable not found; cannot install uv"
}

$script:UvReady = $false
$script:UsePythonModuleForUv = $false
$script:PythonCmd = $null

function Ensure-UvReady {
    if ($script:UvReady) {
        return
    }

    if (Get-Command uv -ErrorAction SilentlyContinue) {
        $script:UsePythonModuleForUv = $false
        $script:UvReady = $true
        return
    }

    if (-not $script:PythonCmd) {
        $script:PythonCmd = Get-PythonCommand
    }

    & $script:PythonCmd -m pip install uv
    $script:UsePythonModuleForUv = $true
    $script:UvReady = $true
}

function Invoke-Uv {
    param(
        [string]$TargetDir,
        [string[]]$Args
    )

    Ensure-UvReady

    Push-Location $TargetDir
    try {
        if ($script:UsePythonModuleForUv) {
            & $script:PythonCmd -m uv @Args
        }
        else {
            & uv @Args
        }
    }
    finally {
        Pop-Location
    }
}

Ensure-Directory "$TargetDir/app/api/v1"
Ensure-Directory "$TargetDir/app/services"
Ensure-Directory "$TargetDir/app/db"
Ensure-Directory "$TargetDir/app/schemas"
Ensure-Directory "$TargetDir/tests"
Ensure-Directory "$TargetDir/alembic"

Write-IfMissing "$TargetDir/app/__init__.py" ""
Write-IfMissing "$TargetDir/app/api/__init__.py" ""
Write-IfMissing "$TargetDir/app/api/v1/__init__.py" ""
Write-IfMissing "$TargetDir/app/services/__init__.py" ""
Write-IfMissing "$TargetDir/app/db/__init__.py" ""
Write-IfMissing "$TargetDir/app/schemas/__init__.py" ""

Write-IfMissing "$TargetDir/app/settings.py" @'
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
'@

Write-IfMissing "$TargetDir/app/db/session.py" @'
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
'@

Write-IfMissing "$TargetDir/app/api/deps.py" @'
from fastapi import Depends
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.settings import Settings, get_settings


def get_settings_dep() -> Settings:
    return get_settings()


def db_session(db: Session = Depends(get_db)) -> Session:
    return db
'@

Write-IfMissing "$TargetDir/app/api/v1/health.py" @'
from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
'@

Write-IfMissing "$TargetDir/app/main.py" @'
from contextlib import asynccontextmanager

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
'@

Write-IfMissing "$TargetDir/tests/test_health.py" @'
from app.main import app


def test_health_route_exists() -> None:
    paths = {getattr(route, "path", "") for route in app.routes}
    assert "/health" in paths
'@

Write-IfMissing "$TargetDir/requirements.txt" @'
fastapi>=0.115
uvicorn[standard]>=0.30
sqlalchemy>=2.0
pydantic-settings>=2.4
alembic>=1.13
pytest>=8.0
httpx>=0.27
'@

Write-IfMissing "$TargetDir/.env.example" @'
APP_ENV=local
DATABASE_URL=<your-database-url>
JWT_SECRET=replace-me-with-at-least-16-characters
ALLOWED_ORIGINS=http://localhost:3000
LOG_LEVEL=INFO
'@

Ensure-GitIgnoreEntries -Path "$TargetDir/.gitignore" -Entries @(
    ".env",
    ".env.local",
    ".env.test",
    ".venv/",
    "__pycache__/",
    "*.pyc"
)

Write-Output "scaffold complete: $TargetDir"
if ($SkipBootstrap) {
    Write-Output "bootstrap skipped (-SkipBootstrap)"
}
else {
    Write-Output "bootstrapping python environment..."
    Invoke-Uv -TargetDir $TargetDir -Args @("venv", ".venv")
    Invoke-Uv -TargetDir $TargetDir -Args @("pip", "install", "-r", "requirements.txt")
    Write-Output "bootstrap complete: $TargetDir/.venv and requirements installed"
}
