param(
    [int]$Port = 8765,
    [string]$Title = "Codex",
    [int]$Fps = 18,
    [int]$Quality = 66,
    [int]$MaxWidth = 1280,
    [switch]$SkipInstall,
    [switch]$KeepExisting
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Venv = Join-Path $Root ".venv"
$Python = Join-Path $Venv "Scripts\python.exe"
$Tools = Join-Path $Root "tools"
$Cloudflared = Join-Path $Tools "cloudflared.exe"
$ServerLog = Join-Path $Root "mirror-cloudflare.log"
$ServerErr = Join-Path $Root "mirror-cloudflare.err.log"
$TunnelLog = Join-Path $Root "cloudflared.log"
$TunnelErr = Join-Path $Root "cloudflared.err.log"

function New-RemoteToken {
    param([int]$Bytes = 24)
    $buffer = New-Object byte[] $Bytes
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($buffer)
    return [Convert]::ToBase64String($buffer).TrimEnd("=").Replace("+", "-").Replace("/", "_")
}

if (!(Test-Path $Python)) {
    python -m venv $Venv
}

if (!$SkipInstall) {
    & $Python -m pip install --disable-pip-version-check -r (Join-Path $Root "requirements.txt")
}

if (!(Test-Path $Tools)) {
    New-Item -ItemType Directory -Force -Path $Tools | Out-Null
}

if (!(Test-Path $Cloudflared)) {
    Write-Host "Downloading cloudflared..."
    Invoke-WebRequest -Uri "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe" -OutFile $Cloudflared
}

if (!$KeepExisting) {
    & (Join-Path $Root "Stop-CodexMirror.ps1") | Out-Null
}

Remove-Item -LiteralPath $ServerLog,$ServerErr,$TunnelLog,$TunnelErr -ErrorAction SilentlyContinue

$Token = New-RemoteToken
$ServerArgs = @(
    "server.py",
    "--host", "127.0.0.1",
    "--port", "$Port",
    "--title", "$Title",
    "--fps", "$Fps",
    "--quality", "$Quality",
    "--max-width", "$MaxWidth",
    "--pin", "$Token"
)

$server = Start-Process -FilePath $Python -ArgumentList $ServerArgs -WorkingDirectory $Root -WindowStyle Hidden -RedirectStandardOutput $ServerLog -RedirectStandardError $ServerErr -PassThru

$ready = $false
for ($i = 0; $i -lt 25; $i++) {
    Start-Sleep -Milliseconds 400
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/status?pin=$Token" -UseBasicParsing -TimeoutSec 2
        if ($response.StatusCode -eq 200) {
            $ready = $true
            break
        }
    } catch {}
}

if (!$ready) {
    Write-Host "Codex Mirror did not start. Server log:"
    Get-Content -LiteralPath $ServerLog -ErrorAction SilentlyContinue
    Get-Content -LiteralPath $ServerErr -ErrorAction SilentlyContinue
    exit 1
}

$TunnelArgs = @("tunnel", "--no-autoupdate", "--url", "http://127.0.0.1:$Port")
$tunnel = Start-Process -FilePath $Cloudflared -ArgumentList $TunnelArgs -WorkingDirectory $Root -WindowStyle Hidden -RedirectStandardOutput $TunnelLog -RedirectStandardError $TunnelErr -PassThru

$TunnelUrl = ""
for ($i = 0; $i -lt 60; $i++) {
    Start-Sleep -Milliseconds 500
    $text = ""
    if (Test-Path $TunnelLog) { $text += (Get-Content -LiteralPath $TunnelLog -Raw -ErrorAction SilentlyContinue) }
    if (Test-Path $TunnelErr) { $text += "`n" + (Get-Content -LiteralPath $TunnelErr -Raw -ErrorAction SilentlyContinue) }
    $match = [regex]::Match($text, "https://[A-Za-z0-9-]+\.trycloudflare\.com")
    if ($match.Success) {
        $TunnelUrl = $match.Value
        break
    }
}

if (!$TunnelUrl) {
    Write-Host "Cloudflare tunnel did not return a URL yet. Logs:"
    Get-Content -LiteralPath $TunnelLog -ErrorAction SilentlyContinue
    Get-Content -LiteralPath $TunnelErr -ErrorAction SilentlyContinue
    exit 1
}

$RemoteUrl = "$TunnelUrl/?pin=$Token"
$InstallUrl = "$TunnelUrl/install.mobileconfig?pin=$Token"
$Summary = Join-Path $Root "remote-current.txt"

@(
    "mode=cloudflare",
    "remote_url=$RemoteUrl",
    "install_url=$InstallUrl",
    "token=$Token",
    "server_pid=$($server.Id)",
    "tunnel_pid=$($tunnel.Id)"
) | Set-Content -LiteralPath $Summary -Encoding UTF8

Write-Host ""
Write-Host "Codex Mirror remote mode is running."
Write-Host "Server PID: $($server.Id)"
Write-Host "Tunnel PID: $($tunnel.Id)"
Write-Host "Remote URL:"
Write-Host $RemoteUrl
Write-Host "Install icon:"
Write-Host $InstallUrl
Write-Host "Summary file:"
Write-Host $Summary
Write-Host ""
Write-Host "Use Stop-CodexMirror.ps1 to stop both processes."
