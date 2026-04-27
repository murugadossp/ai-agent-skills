---
name: backend-fastapi
description: Use when building, extending, scaffolding, or reviewing a FastAPI backend that should follow production-style patterns for settings, environment files, dependency injection, SQLAlchemy session management, routers, services, auth boundaries, migrations, and tests. Trigger on requests like "build FastAPI backend", "scaffold backend", "add FastAPI endpoint", "set up backend settings", "wire auth dependency", "add Alembic migration", "organize routers and services", or "review FastAPI backend architecture". Use this for FastAPI-specific backend work, not generic Python, Django, or Flask work.
---

# Backend FastAPI

Use this skill for FastAPI backends that need a clean app structure and repeatable production rules.

Keep the scope FastAPI-specific. Do not import product-specific assumptions from another repo unless the user asks for them.

When the repo is brand-new and the user wants a starting structure:

- construct `SKILL_ROOT` as the directory that contains this `SKILL.md`; do not assume the current working directory
- use `bash "$SKILL_ROOT/scripts/scaffold_fastapi_backend.sh" "<backend-dir>"` on Linux, macOS, or WSL
- use `powershell -ExecutionPolicy Bypass -File "$SKILL_ROOT/scripts/scaffold_fastapi_backend.ps1" -TargetDir "<backend-dir>"` on native Windows PowerShell
- scaffold into an explicit backend directory such as `backend/` unless the user asks for a different location

## Python Environment Bootstrap

Scaffolding should bootstrap dependencies automatically from the backend directory:

1. If `uv` exists, use it directly.
2. If `uv` is missing, install it via Python and then use `uv`.
3. Create `.venv` in the backend folder.
4. Install `requirements.txt`.

If bootstrap must be skipped (for example, no-network CI), use:

- shell script: `--skip-bootstrap`
- PowerShell script: `-SkipBootstrap`

Prefer `uv` for speed and repeatability. If the target repo already has a stronger package manager convention, follow the existing convention.

## Default Approach

1. Inspect the existing backend layout before changing anything.
2. Preserve established conventions when the repo already has a structure.
3. If the repo is new or inconsistent, converge on:
   - `app/main.py`
   - `app/settings.py`
   - `app/api/`
   - `app/services/`
   - `app/db/`
   - `app/models/` or `app/db/models.py`
   - `app/schemas/`
   - `alembic/`
   - `tests/`
4. Keep routers thin. Move business logic into services.
5. Use FastAPI dependencies for DB sessions, auth resolution, and settings access.
6. Validate configuration early and fail loudly on risky mismatches.

## Environment Rules

Use this env-file convention unless the repo already has a stronger standard:

- `.env.local` for local development
- `.env.local` for staging when staging intentionally shares non-production resources
- `.env` for production fallback
- `.env.example` committed to the repo as the canonical template

Do not commit `.env`, `.env.local`, `.env.test`, or `.venv/`.

Require an explicit app environment variable such as `APP_ENV`. Do not silently guess. Unknown or missing values should fail at startup with a clear message.

If the project needs stronger isolation, recommend a stricter split such as separate staging env files and separate staging resources. Do not force that split if the user explicitly wants staging to behave like local.

See:
- `references/settings-and-env.md`
- `references/database-sqlalchemy.md`
- `references/dependencies-and-auth.md`
- `references/testing.md`
- `$SKILL_ROOT/scripts/scaffold_fastapi_backend.sh`
- `$SKILL_ROOT/scripts/scaffold_fastapi_backend.ps1`

## Non-Goals

Do not bake these into the skill by default:

- Firebase-specific auth flows
- Product-specific env names such as `MEDSCRIBE_ENV`
- Domain policy rules tied to one product
- LLM or agent runtime assumptions
- Cloud-provider-specific deployment logic unless the user asks for it

## Work Style

- Prefer explicit startup wiring through FastAPI lifespan.
- Prefer SQLAlchemy session dependencies over ad hoc global sessions.
- Prefer route dependencies for authorization gates.
- Add tests for env resolution and dependency behavior, not only endpoint happy paths.
- When a repo already has conventions, adapt this skill to that codebase instead of forcing a full rewrite.
