@echo off
setlocal
cd /d "%~dp0"
echo.
echo ================================================
echo Bible (KJV ^& Swahili) - Bible Database Builder
echo ================================================
echo.
where py >nul 2>&1
if %errorlevel%==0 (
    set "PY=py"
) else (
    where python >nul 2>&1
    if errorlevel 1 (
        echo Python 3 is required.
        echo Install Python 3.11+ and ensure it is on PATH.
        pause
        exit /b 1
    )
    set "PY=python"
)
%PY% tools\build.py
if errorlevel 1 (
    echo.
    echo BUILD FAILED.
    pause
    exit /b 1
)
echo.
echo BUILD SUCCESSFUL.
pause
