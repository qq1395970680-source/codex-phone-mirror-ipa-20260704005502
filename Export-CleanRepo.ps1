param(
    [string]$Destination = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Outputs = Split-Path -Parent $Root

if (!$Destination) {
    $Destination = Join-Path $Outputs "codex-phone-mirror-repo"
}

$Zip = "$Destination.zip"
$Include = @(
    ".github",
    "ios",
    ".gitignore",
    "README.md",
    "BUILD_STATUS.md",
    "GITHUB_BUILD_STEPS.md",
    "IPA_BUILD_BLOCKER.md",
    "requirements.txt",
    "server.py",
    "Start-CodexMirror.ps1",
    "Start-CodexMirror-Cloudflare.ps1",
    "Start-CodexMirror-Tailscale.ps1",
    "Stop-CodexMirror.ps1",
    "Export-CleanRepo.ps1",
    "Publish-GitHubRepo.ps1",
    "Save-GitHubToken.ps1",
    "Build-IPA-With-GitHub.ps1",
    "Build-IPA-With-GitHubApi.ps1",
    "Setup-GitHubAndBuild.ps1"
)

$ForbiddenNamePattern = "remote-current|\.venv|cloudflared|\.log$|tools|\.secrets|__pycache__|\.pyc$|\.ipa$"
$ForbiddenTextValues = @()
$RemoteCurrent = Join-Path $Root "remote-current.txt"
if (Test-Path -LiteralPath $RemoteCurrent) {
    $remoteText = Get-Content -LiteralPath $RemoteCurrent -Raw
    foreach ($line in ($remoteText -split "`r?`n")) {
        if ($line -match "^(remote_url|install_url|token)=(.+)$") {
            $ForbiddenTextValues += $Matches[2].Trim()
        }
    }
}

Remove-Item -LiteralPath $Destination -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $Zip -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $Destination | Out-Null

foreach ($item in $Include) {
    $source = Join-Path $Root $item
    if (!(Test-Path -LiteralPath $source)) {
        throw "Missing required item: $item"
    }
    Copy-Item -LiteralPath $source -Destination (Join-Path $Destination $item) -Recurse -Force
}

$badNames = Get-ChildItem -LiteralPath $Destination -Recurse -Force | Where-Object {
    $_.FullName.Substring($Destination.Length) -match $ForbiddenNamePattern
}

if ($badNames) {
    $badNames | ForEach-Object { Write-Error "Forbidden file in clean repo: $($_.FullName)" }
    throw "Clean repo contains forbidden files"
}

$textFiles = Get-ChildItem -LiteralPath $Destination -Recurse -File -Force | Where-Object { $_.Length -lt 250000 }
foreach ($file in $textFiles) {
    $text = Get-Content -LiteralPath $file.FullName -Raw -ErrorAction SilentlyContinue
    if (!$text) {
        continue
    }
    foreach ($value in $ForbiddenTextValues) {
        if ($value -and $text.Contains($value)) {
            throw "Clean repo contains live tunnel URL/token in $($file.FullName)"
        }
    }
}

Compress-Archive -Path $Destination -DestinationPath $Zip -Force

Write-Host "Clean repo:"
Write-Host $Destination
Write-Host "Clean repo zip:"
Write-Host $Zip
