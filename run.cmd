@echo off
REM ===============================================================
REM  NCIA UGRC v0.10.0-rc1 - RUN
REM  Starts backend (uvicorn :8010) + frontend dev (vite :5173),
REM  bootstraps a security-admin user if one is needed, and opens
REM  the browser.
REM
REM  Env overrides:
REM    UGRC_BOOTSTRAP_USERNAME  default: admin
REM    UGRC_BOOTSTRAP_PASSWORD  default: ChangeMe!2026
REM    UGRC_BOOTSTRAP_CLEARANCE default: NATO RESTRICTED
REM    UGRC_DB_URL              default: sqlite+aiosqlite:///./data/ncia_ugrc.db
REM ===============================================================
setlocal
cd /d "%~dp0"

echo.
echo === NCIA UGRC v0.10.0-rc1 - RUN ===
echo.

if not exist .venv\Scripts\python.exe (
    echo [FAIL] .venv not found. Run build.cmd first.
    exit /b 1
)
call .venv\Scripts\activate.bat

if not exist data mkdir data
if not defined UGRC_DB_URL set "UGRC_DB_URL=sqlite+aiosqlite:///./data/ncia_ugrc.db"
if not defined UGRC_BOOTSTRAP_USERNAME set "UGRC_BOOTSTRAP_USERNAME=admin"
if not defined UGRC_BOOTSTRAP_PASSWORD set "UGRC_BOOTSTRAP_PASSWORD=ChangeMe!2026"
if not defined UGRC_BOOTSTRAP_CLEARANCE set "UGRC_BOOTSTRAP_CLEARANCE=NATO RESTRICTED"

echo Bootstrapping security-admin user (idempotent)...
python scripts\bootstrap_admin.py
if errorlevel 1 (
    echo [WARN] bootstrap_admin failed - continuing anyway.
)

REM --- launch backend in its own window ---
start "NCIA UGRC backend" cmd /k "call .venv\Scripts\activate.bat && set UGRC_DB_URL=%UGRC_DB_URL% && python -m uvicorn app.main:app --app-dir backend --port 8010"

REM --- launch frontend dev server (vite, port 5173 by default) ---
if exist frontend\node_modules (
    start "NCIA UGRC frontend" cmd /k "cd frontend && npm run dev"
) else (
    echo [WARN] frontend\node_modules missing - run build.cmd or use the dist bundle.
)

REM --- give them a moment to bind their ports ---
echo Waiting 8 seconds for servers to start...
timeout /t 8 /nobreak >nul

REM --- open the SPA in the default browser ---
start "" http://localhost:5173/

echo.
echo Servers started in their own windows:
echo   - Backend  : http://localhost:8010/  (FastAPI; /healthz, /docs)
echo   - Frontend : http://localhost:5173/  (Vite dev, proxies /api -^> :8010)
echo.
echo Default login:
echo   username : %UGRC_BOOTSTRAP_USERNAME%
echo   password : %UGRC_BOOTSTRAP_PASSWORD%
echo.
echo Close the backend/frontend windows to stop them. Press any key here to dismiss this launcher.
pause >nul
endlocal
