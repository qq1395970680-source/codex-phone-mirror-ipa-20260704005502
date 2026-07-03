$ErrorActionPreference = "SilentlyContinue"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Python = Join-Path $Root ".venv\Scripts\python.exe"
$Cloudflared = Join-Path $Root "tools\cloudflared.exe"

$targets = Get-CimInstance Win32_Process | Where-Object {
    (($_.ExecutablePath -eq $Python) -and ($_.CommandLine -like "*server.py*")) -or
    (($_.ExecutablePath -eq $Cloudflared) -and ($_.CommandLine -like "*tunnel*--url*"))
}

foreach ($target in $targets) {
    Stop-Process -Id $target.ProcessId -Force
}

Write-Host "Stopped Codex Mirror processes from $Root"
