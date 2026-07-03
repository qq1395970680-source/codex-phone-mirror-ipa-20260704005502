param(
    [int]$Port = 8765,
    [string]$Title = "Codex",
    [int]$Fps = 18,
    [int]$Quality = 66,
    [int]$MaxWidth = 1280,
    [switch]$InstallTailscale,
    [switch]$SkipInstall,
    [switch]$Foreground
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Venv = Join-Path $Root ".venv"
$Python = Join-Path $Venv "Scripts\python.exe"
$TailscaleExe = "C:\Program Files\Tailscale\tailscale.exe"

function New-RemoteToken {
    param([int]$Bytes = 24)
    $buffer = New-Object byte[] $Bytes
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($buffer)
    return [Convert]::ToBase64String($buffer).TrimEnd("=").Replace("+", "-").Replace("/", "_")
}

if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    $TailscaleExe = (Get-Command tailscale).Source
}

if (!(Test-Path -LiteralPath $TailscaleExe)) {
    if ($InstallTailscale) {
        winget install --id Tailscale.Tailscale --source winget --accept-source-agreements --accept-package-agreements
        if (Get-Command tailscale -ErrorAction SilentlyContinue) {
            $TailscaleExe = (Get-Command tailscale).Source
        }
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

$TailscaleIp = (& $TailscaleExe ip -4 2>$null | Select-Object -First 1)
if ($TailscaleIp) { $TailscaleIp = $TailscaleIp.Trim() }
if (!$TailscaleIp) {
    Write-Host "Tailscale is installed but not logged in. Opening login flow..."
    & $TailscaleExe up
    $TailscaleIp = (& $TailscaleExe ip -4 2>$null | Select-Object -First 1)
    if ($TailscaleIp) { $TailscaleIp = $TailscaleIp.Trim() }
}

if (!$TailscaleIp) {
    Write-Host "Could not get a Tailscale IP. Finish login first, then run this script again."
    exit 1
}

$Token = New-RemoteToken
$Url = "http://$TailscaleIp`:$Port/"
$PinnedUrl = "http://$TailscaleIp`:$Port/?pin=$Token"
$InstallUrl = "http://$TailscaleIp`:$Port/install.mobileconfig"
$Summary = Join-Path $Root "remote-current.txt"
$ServerLog = Join-Path $Root "mirror-tailscale.log"
$ServerErr = Join-Path $Root "mirror-tailscale.err.log"

& (Join-Path $Root "Stop-CodexMirror.ps1") | Out-Null

@(
    "mode=tailscale",
    "remote_url=$Url",
    "pinned_url=$PinnedUrl",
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

$ServerArgs = @(
    (Join-Path $Root "server.py"),
    "--host", "0.0.0.0",
    "--port", "$Port",
    "--title", "$Title",
    "--fps", "$Fps",
    "--quality", "$Quality",
    "--max-width", "$MaxWidth",
    "--allow-tailnet-without-pin",
    "--pin", "$Token"
)

if ($Foreground) {
    & $Python $ServerArgs
} else {
    $server = Start-Process -FilePath $Python -ArgumentList $ServerArgs -WorkingDirectory $Root -WindowStyle Hidden -RedirectStandardOutput $ServerLog -RedirectStandardError $ServerErr -PassThru
    Add-Content -LiteralPath $Summary -Value "server_pid=$($server.Id)"
    Start-Sleep -Milliseconds 800
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/status?pin=$Token" -UseBasicParsing -TimeoutSec 4
        if ($response.StatusCode -eq 200) {
            Write-Host "Server PID: $($server.Id)"
            Write-Host "Local status verified."
        }
    } catch {
        Write-Host "Server did not verify yet. Logs:"
        Get-Content -LiteralPath $ServerLog -ErrorAction SilentlyContinue
        Get-Content -LiteralPath $ServerErr -ErrorAction SilentlyContinue
        exit 1
    }
}
