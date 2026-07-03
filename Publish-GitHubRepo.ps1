param(
    [Parameter(Mandatory = $true)]
    [string]$RemoteUrl,
    [string]$Branch = "main",
    [string]$CommitMessage = "Build Codex Mirror IPA workflow"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Outputs = Split-Path -Parent $Root
$RepoDir = Join-Path $Outputs "codex-phone-mirror-repo"

& (Join-Path $Root "Export-CleanRepo.ps1") -Destination $RepoDir

Push-Location $RepoDir
try {
    if (!(Test-Path -LiteralPath ".git")) {
        git init
    }

    $localName = git config --local user.name 2>$null
    if (!$localName) {
        git config --local user.name "Codex Mirror Builder"
    }

    $localEmail = git config --local user.email 2>$null
    if (!$localEmail) {
        git config --local user.email "codex-mirror@example.invalid"
    }

    git checkout -B $Branch
    git add -A

    $hasChanges = $true
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        $hasChanges = $false
    }

    if ($hasChanges) {
        git commit -m $CommitMessage
    }

    $existingRemote = git remote get-url origin 2>$null
    if ($LASTEXITCODE -eq 0) {
        git remote set-url origin $RemoteUrl
    } else {
        git remote add origin $RemoteUrl
    }

    git push -u origin $Branch
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "Pushed clean repo to:"
Write-Host $RemoteUrl
Write-Host ""
Write-Host "Open GitHub Actions and run/download:"
Write-Host "Actions -> Build TrollStore IPA -> CodexMirror-TrollStore-IPA"
