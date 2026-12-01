$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

$AppVersion = python -c "from version import __version__; print(__version__)"
if ($LASTEXITCODE -ne 0) { throw "Could not read the application version." }
$Version = if ($env:VERSION) { $env:VERSION -replace '^v', '' } else { $AppVersion }
$ProductVersion = if ($Version -match '^\d+\.\d+\.\d+$') { $Version } else { $AppVersion }

$DistributionDir = Join-Path $ProjectRoot "distribution"
$OutputFile = Join-Path $DistributionDir "LightDockerManager-$Version-x86_64.msi"
$Wix = Get-Command wix -CommandType Application -ErrorAction Stop

Remove-Item -Recurse -Force build, dist -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $DistributionDir | Out-Null

python -m PyInstaller `
    --name LightDockerManager `
    --windowed `
    --onefile `
    --noconfirm `
    --clean `
    --icon packaging/icon.ico `
    --add-data "i18n;i18n" `
    --add-data "packaging/icon.png;packaging" `
    --add-data "packaging/apply_windows_update.ps1;packaging" `
    main.py
if ($LASTEXITCODE -ne 0) { throw "PyInstaller build failed." }

& $Wix.Source build "$PSScriptRoot/windows_installer.wxs" `
    -arch x64 `
    -d "ProductVersion=$ProductVersion" `
    -d "AppExe=$ProjectRoot/dist/LightDockerManager.exe" `
    -d "AppIcon=$PSScriptRoot/icon.ico" `
    -pdbtype none `
    -out $OutputFile
if ($LASTEXITCODE -ne 0) { throw "MSI build failed." }
Remove-Item -Recurse -Force build, dist

Write-Host "Built: $OutputFile"
