param(
    [int]$Port = 8765,
    [string]$Title = "Codex",
    [int]$Fps = 18,
    [int]$Quality = 58,
    [int]$MaxWidth = 1152,
    [switch]$InstallTailscale,
    [switch]$SkipInstall
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Venv = Join-Path $Root ".venv"
$Python = Join-Path $Venv "Scripts\python.exe"

function New-RemoteToken {
    param([int]$Bytes = 24)
    $buffer = New-Object byte[] $Bytes
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($buffer)
    return [Convert]::ToBase64String($buffer).TrimEnd("=").Replace("+", "-").Replace("/", "_")
}

if (!(Get-Command tailscale -ErrorAction SilentlyContinue)) {
    if ($InstallTailscale) {
        winget install --id Tailscale.Tailscale --source winget --accept-source-agreements --accept-package-agreements
    } else {
        Write-Host "Tailscale is not installed. Install it with:"
        Write-Host "winget install --id Tailscale.Tailscale --source winget"
        Write-Host "Then log in on Windows and iPhone with the same free account."
        exit 1
    }
}

if (!(Test-Path $Python)) {
    python -m venv $Venv
}

if (!$SkipInstall) {
    & $Python -m pip install --disable-pip-version-check -r (Join-Path $Root "requirements.txt")
}

$TailscaleIp = (& tailscale ip -4 2>$null | Select-Object -First 1).Trim()
if (!$TailscaleIp) {
    Write-Host "Tailscale is installed but not logged in. Opening login flow..."
    tailscale up
    $TailscaleIp = (& tailscale ip -4 2>$null | Select-Object -First 1).Trim()
}

if (!$TailscaleIp) {
    Write-Host "Could not get a Tailscale IP. Finish login first, then run this script again."
    exit 1
}

$Token = New-RemoteToken
$Url = "http://$TailscaleIp`:$Port/?pin=$Token"
$InstallUrl = "http://$TailscaleIp`:$Port/install.mobileconfig?pin=$Token"
$Summary = Join-Path $Root "remote-current.txt"

@(
    "mode=tailscale",
    "remote_url=$Url",
    "install_url=$InstallUrl",
    "token=$Token",
    "tailscale_ip=$TailscaleIp"
) | Set-Content -LiteralPath $Summary -Encoding UTF8

Write-Host ""
Write-Host "Codex Mirror Tailscale mode is starting."
Write-Host "iPhone URL:"
Write-Host $Url
Write-Host "Install icon:"
Write-Host $InstallUrl
Write-Host "Summary file:"
Write-Host $Summary
Write-Host ""

& $Python (Join-Path $Root "server.py") --host 0.0.0.0 --port $Port --title $Title --fps $Fps --quality $Quality --max-width $MaxWidth --pin $Token
