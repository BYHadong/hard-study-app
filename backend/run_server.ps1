$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PythonExe = Join-Path $ScriptDir ".venv\Scripts\python.exe"

if (-not (Test-Path $PythonExe)) {
    Write-Error "Virtual environment not found at $PythonExe"
    exit 1
}

Set-Location $ScriptDir
Write-Host "Starting Hard Study Working backend on http://0.0.0.0:8765 ..."
& $PythonExe -m uvicorn app.main:app --host 0.0.0.0 --port 8765 --reload
