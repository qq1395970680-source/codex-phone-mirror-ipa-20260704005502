param(
    [int]$Port = 8765,
    [string]$Title = "Codex",
    [int]$Fps = 18,
    [int]$Quality = 58,
    [int]$MaxWidth = 1152,
    [string]$Pin = "",
    [string]$PublicUrl = "",
    [switch]$ShortPin,
    [switch]$SkipInstall
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Venv = Join-Path $Root ".venv"
$Python = Join-Path $Venv "Scripts\python.exe"

if (!(Test-Path $Python)) {
    python -m venv $Venv
}

if (!$SkipInstall) {
    & $Python -m pip install --disable-pip-version-check -r (Join-Path $Root "requirements.txt")
}

$ArgsList = @(
    (Join-Path $Root "server.py"),
    "--host", "0.0.0.0",
    "--port", "$Port",
    "--title", "$Title",
    "--fps", "$Fps",
    "--quality", "$Quality",
    "--max-width", "$MaxWidth"
)

if ($Pin) { $ArgsList += @("--pin", $Pin) }
if ($PublicUrl) { $ArgsList += @("--public-url", $PublicUrl) }
if ($ShortPin) { $ArgsList += "--short-pin" }

& $Python @ArgsList
