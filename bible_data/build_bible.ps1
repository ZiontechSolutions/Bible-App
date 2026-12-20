$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (Get-Command py -ErrorAction SilentlyContinue) {
    py tools\build.py
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
    python tools\build.py
} else {
    throw "Python 3 is required. Install Python 3.11+ and ensure it is on PATH."
}
