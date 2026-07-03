param(
    [string]$Repository = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$SecretDir = Join-Path $Root ".secrets"
$SecretPath = Join-Path $SecretDir "github_pat.dpapi.txt"
$ConfigPath = Join-Path $SecretDir "github_build_config.json"

New-Item -ItemType Directory -Force -Path $SecretDir | Out-Null

$secure = Read-Host "Paste GitHub token. It will be encrypted for this Windows user" -AsSecureString
$secure | ConvertFrom-SecureString | Set-Content -LiteralPath $SecretPath -Encoding UTF8

if ($Repository) {
    $Repository = $Repository.Trim()
    $Repository = $Repository -replace "^https://github\.com/", ""
    $Repository = $Repository -replace "\.git$", ""
    @{ repository = $Repository } | ConvertTo-Json -Compress | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
}

Write-Host "Saved encrypted token:"
Write-Host $SecretPath
if ($Repository) {
    Write-Host "Saved repository:"
    Write-Host $Repository
}
