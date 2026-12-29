param(
    [string]$ReleaseDir = "d:\project\hard_study_working\app\build\windows\x64\runner\Release",
    [string]$OutDir = "d:\project\hard_study_working\installer\dist",
    [string]$BuildDir = "d:\project\hard_study_working\installer\build",
    [string]$Version = "1.0.10"
)

$ErrorActionPreference = "Stop"

$CscPath = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$SetupCs = "d:\project\hard_study_working\installer\SetupProgram.cs"
$AppManifest = "d:\project\hard_study_working\installer\app.manifest"
$AppIcon = "d:\project\hard_study_working\installer\app_icon.ico"

if (-not (Test-Path $CscPath)) {
    throw "csc.exe not found at $CscPath"
}
if (-not (Test-Path $ReleaseDir)) {
    throw "Windows Release directory not found: $ReleaseDir"
}
if (-not (Test-Path $AppManifest)) {
    throw "app.manifest not found at $AppManifest"
}
if (-not (Test-Path $AppIcon)) {
    throw "app_icon.ico not found at $AppIcon"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

$PortableZip = Join-Path $OutDir "HardStudyApp-Portable-$Version-windows-x64.zip"
$PayloadZip = Join-Path $BuildDir "payload.zip"
$SetupExe = Join-Path $OutDir "HardStudyApp-Setup-$Version-windows-x64.exe"

Write-Host "[1/3] Creating Portable ZIP: $PortableZip"
if (Test-Path $PortableZip) { Remove-Item $PortableZip -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($ReleaseDir, $PortableZip, [System.IO.Compression.CompressionLevel]::Optimal, $false)

Write-Host "[2/3] Copying payload.zip for embedded resource"
Copy-Item $PortableZip $PayloadZip -Force

Write-Host "[3/3] Compiling Setup EXE with csc.exe: $SetupExe"
if (Test-Path $SetupExe) { Remove-Item $SetupExe -Force }

& $CscPath `
    /nologo `
    /target:winexe `
    /optimize+ `
    /platform:anycpu `
    /win32manifest:"$AppManifest" `
    /win32icon:"$AppIcon" `
    /out:"$SetupExe" `
    /resource:"$PayloadZip,HardStudyApp.payload.zip" `
    /r:System.dll `
    /r:System.Drawing.dll `
    /r:System.Windows.Forms.dll `
    /r:System.IO.Compression.dll `
    /r:System.IO.Compression.FileSystem.dll `
    "$SetupCs"

if ($LASTEXITCODE -ne 0) {
    throw "csc.exe compilation failed with exit code $LASTEXITCODE"
}

$exeSize = (Get-Item $SetupExe).Length
$zipSize = (Get-Item $PortableZip).Length
Write-Host ("Done! Setup EXE: {0:N0} bytes | Portable ZIP: {1:N0} bytes" -f $exeSize, $zipSize)
