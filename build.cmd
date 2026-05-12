@echo off
REM ===============================================================
REM  NCIA UGRC v0.10.0-rc1 - BUILD
REM  Installs venv + backend + frontend deps, runs the full test
REM  battery, and produces a distributable in .\dist\.
REM ===============================================================
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo.
echo === NCIA UGRC v0.10.0-rc1 - BUILD ===
echo.

REM --- 0. Pre-flight: Python 3.12+ + Node 20+ on PATH ---
where py >nul 2>nul
if errorlevel 1 (
    where python >nul 2>nul
    if errorlevel 1 (
        echo [FAIL] Python is not on PATH. Install Python 3.12+ from python.org
        echo        and make sure "Add Python to PATH" is ticked during install.
        exit /b 1
    )
)
where node >nul 2>nul
if errorlevel 1 (
    echo [FAIL] Node.js is not on PATH. Install Node 20+ from nodejs.org.
    exit /b 1
)

REM --- 1. Python venv ---
if not exist .venv\Scripts\python.exe (
    echo [1/7] Creating Python venv...
    py -3 -m venv .venv 2>nul || python -m venv .venv
    if errorlevel 1 (
        echo [FAIL] Could not create the venv.
        exit /b 1
    )
)
call .venv\Scripts\activate.bat
python -m pip install --upgrade pip --quiet
if errorlevel 1 (
    echo [FAIL] pip upgrade failed.
    exit /b 1
)

REM --- 2. Backend deps ---
echo [2/7] Installing backend dependencies (pip install -e .[dev])...
pip install -e ".[dev]"
if errorlevel 1 (
    echo [FAIL] Backend dependency install failed.
    exit /b 1
)

REM --- 3. Backend regression ---
echo [3/7] Running backend regression (pytest harness/)...
python -m pytest harness/ -q --tb=line
if errorlevel 1 (
    echo [FAIL] Backend regression failed.
    exit /b 1
)

REM --- 4. Frontend deps ---
echo [4/7] Installing frontend dependencies (npm install)...
pushd frontend
call npm install --no-audit --no-fund
if errorlevel 1 (
    echo [FAIL] Frontend dependency install failed.
    popd
    exit /b 1
)

REM --- 5. Frontend typecheck + vitest ---
echo [5/7] tsc --noEmit + vitest...
call npx tsc --noEmit
if errorlevel 1 (
    echo [FAIL] tsc strict-mode failed.
    popd
    exit /b 1
)
call npx vitest run
if errorlevel 1 (
    echo [FAIL] Frontend tests failed.
    popd
    exit /b 1
)

REM --- 6. Frontend production build ---
echo [6/7] Building frontend production bundle (vite build)...
call npm run build
if errorlevel 1 (
    echo [FAIL] Frontend build failed.
    popd
    exit /b 1
)
popd

REM --- 7. Stage distributable ---
echo [7/7] Staging distributable in .\dist\ ...
if exist dist rmdir /s /q dist
mkdir dist
mkdir dist\backend
mkdir dist\frontend
mkdir dist\scripts
mkdir dist\deploy
xcopy /S /E /Y /Q backend dist\backend >nul
xcopy /S /E /Y /Q frontend\dist dist\frontend >nul
xcopy /S /E /Y /Q scripts dist\scripts >nul
xcopy /S /E /Y /Q deploy dist\deploy >nul
copy /Y run.cmd dist\run.cmd >nul
copy /Y pyproject.toml dist\pyproject.toml >nul
if exist README.en.md copy /Y README.en.md dist\README.en.md >nul
if exist README.es.md copy /Y README.es.md dist\README.es.md >nul

echo.
echo === BUILD OK ===
echo Distributable: %CD%\dist
echo To launch:    run.cmd
echo.
endlocal
exit /b 0
