param(
    [string]$Repository = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

Start-Process "https://github.com/new"
Start-Process "https://github.com/settings/personal-access-tokens/new"

Write-Host ""
Write-Host "Create a public GitHub repository, then create a token for that repository."
Write-Host "Fine-grained token permissions:"
Write-Host "  Contents: Read and write"
Write-Host "  Actions: Read and write"
Write-Host "  Workflows: Read and write"
Write-Host ""
Write-Host "Do not paste the token into chat. Paste it only into this PowerShell window."
Write-Host ""

if (!$Repository) {
    $Repository = Read-Host "Repository (owner/repo or https://github.com/owner/repo)"
}

& (Join-Path $Root "Save-GitHubToken.ps1") -Repository $Repository
& (Join-Path $Root "Build-IPA-With-GitHubApi.ps1")

Write-Host ""
Write-Host "Done. If the workflow succeeded, the IPA is in:"
Write-Host "C:\Users\Q\Documents\Codex\2026-07-01\new-chat\outputs\CodexMirror-TrollStore.ipa"
