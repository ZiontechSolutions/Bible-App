@echo off
setlocal
cd /d "%~dp0.."
where py >nul 2>&1
if %errorlevel%==0 (
  py -m unittest discover -s tests -p "test_*.py" -v
) else (
  python -m unittest discover -s tests -p "test_*.py" -v
)
pause
