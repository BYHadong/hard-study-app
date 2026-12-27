$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VenvPython = Join-Path $ScriptDir ".venv\Scripts\python.exe"
$WatcherScript = Join-Path $ScriptDir "watcher.py"

if (Test-Path $VenvPython) {
    $PythonExe = $VenvPython
} elseif (Test-Path "C:\Python313\python.exe") {
    $PythonExe = "C:\Python313\python.exe"
} else {
    $PythonExe = "python"
}

& $PythonExe $WatcherScript @args
exit $LASTEXITCODE
