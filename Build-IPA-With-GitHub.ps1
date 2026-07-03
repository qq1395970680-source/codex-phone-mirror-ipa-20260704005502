param(
    [string]$Repository = "",
    [string]$Branch = "main",
    [int]$TimeoutMinutes = 30
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Outputs = Split-Path -Parent $Root
$RepoDir = Join-Path $Outputs "codex-phone-mirror-repo"
$SecretPath = Join-Path $Root ".secrets\github_pat.dpapi.txt"
$ConfigPath = Join-Path $Root ".secrets\github_build_config.json"
$OutIpa = Join-Path $Outputs "CodexMirror-TrollStore.ipa"

function Get-PlainToken {
    if (!(Test-Path -LiteralPath $SecretPath)) {
        throw "Missing encrypted token. Run Save-GitHubToken.ps1 first."
    }
    $secure = (Get-Content -LiteralPath $SecretPath -Raw).Trim() | ConvertTo-SecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    }
}

function Invoke-GitHubApi {
    param(
        [string]$Method,
        [string]$Url,
        [string]$Token,
        [object]$Body = $null,
        [string]$OutFile = ""
    )
    $headers = @{
        Authorization = "Bearer $Token"
        Accept = "application/vnd.github+json"
        "X-GitHub-Api-Version" = "2022-11-28"
    }
    if ($OutFile) {
        Invoke-WebRequest -Method $Method -Uri $Url -Headers $headers -OutFile $OutFile
        return
    }
    if ($Body -ne $null) {
        $json = $Body | ConvertTo-Json -Depth 20 -Compress
        $result = Invoke-RestMethod -Method $Method -Uri $Url -Headers $headers -ContentType "application/json" -Body $json
    } else {
        $result = Invoke-RestMethod -Method $Method -Uri $Url -Headers $headers
    }
    if ($null -ne $result) {
        return ($result | ConvertTo-Json -Depth 100 -Compress)
    }
    return ""
}

if (!$Repository -and (Test-Path -LiteralPath $ConfigPath)) {
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
    $Repository = [string]$config.repository
}

if (!$Repository) {
    throw "Missing repository. Pass -Repository owner/repo or save it with Save-GitHubToken.ps1 -Repository owner/repo."
}

$Repository = $Repository.Trim()
$Repository = $Repository -replace "^https://github\.com/", ""
$Repository = $Repository -replace "\.git$", ""
if ($Repository -notmatch "^[^/]+/[^/]+$") {
    throw "Repository must be owner/repo or https://github.com/owner/repo"
}

$Token = Get-PlainToken

try {
    Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository" -Token $Token | Out-Null
} catch {
    throw "Cannot access $Repository with the saved token. Check repo access and token permissions."
}

& (Join-Path $Root "Export-CleanRepo.ps1") -Destination $RepoDir

Push-Location $RepoDir
try {
    if (!(Test-Path -LiteralPath ".git")) {
        git init | Out-Null
    }
    git config --local user.name "Codex Mirror Builder"
    git config --local user.email "codex-mirror@example.invalid"
    git checkout -B $Branch | Out-Null
    git add -A
    git diff --cached --quiet
    if ($LASTEXITCODE -ne 0) {
        git commit -m "Build Codex Mirror IPA workflow" | Out-Null
    }
    $RemoteUrl = "https://github.com/$Repository.git"
    if (git remote get-url origin 2>$null) {
        git remote set-url origin $RemoteUrl
    } else {
        git remote add origin $RemoteUrl
    }
    git -c "http.https://github.com/.extraheader=AUTHORIZATION: bearer $Token" push -u origin $Branch | Out-Null
    $CommitSha = git rev-parse HEAD
} finally {
    Pop-Location
}

$workflowPath = ".github/workflows/build-trollstore-ipa.yml"
$dispatchBody = @{ ref = $Branch }
Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/actions/workflows/build-trollstore-ipa.yml/dispatches" -Token $Token -Body $dispatchBody | Out-Null

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
$run = $null
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 10
    $runsJson = Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/actions/workflows/build-trollstore-ipa.yml/runs?branch=$Branch&per_page=10" -Token $Token
    $runs = $runsJson | ConvertFrom-Json
    $run = $runs.workflow_runs | Where-Object { $_.head_sha -eq $CommitSha } | Select-Object -First 1
    if (!$run) {
        $run = $runs.workflow_runs | Select-Object -First 1
    }
    if ($run -and $run.status -eq "completed") {
        break
    }
    if ($run) {
        Write-Host "Workflow run $($run.id): $($run.status) / $($run.conclusion)"
    } else {
        Write-Host "Waiting for workflow run..."
    }
}

if (!$run) {
    throw "No workflow run found before timeout."
}
if ($run.status -ne "completed" -or $run.conclusion -ne "success") {
    throw "Workflow did not succeed. Run id: $($run.id), status: $($run.status), conclusion: $($run.conclusion)"
}

$artifactsJson = Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/actions/runs/$($run.id)/artifacts" -Token $Token
$artifacts = $artifactsJson | ConvertFrom-Json
$artifact = $artifacts.artifacts | Where-Object { $_.name -eq "CodexMirror-TrollStore-IPA" } | Select-Object -First 1
if (!$artifact) {
    throw "IPA artifact was not found in workflow run $($run.id)."
}

$artifactZip = Join-Path $Outputs "CodexMirror-TrollStore-IPA-artifact.zip"
Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/actions/artifacts/$($artifact.id)/zip" -Token $Token -OutFile $artifactZip | Out-Null

$extractDir = Join-Path $Outputs "CodexMirror-TrollStore-IPA-artifact"
Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
Expand-Archive -LiteralPath $artifactZip -DestinationPath $extractDir -Force
$ipa = Get-ChildItem -LiteralPath $extractDir -Recurse -Filter "*.ipa" | Select-Object -First 1
if (!$ipa) {
    throw "Downloaded artifact did not contain an IPA."
}
Copy-Item -LiteralPath $ipa.FullName -Destination $OutIpa -Force

Write-Host "IPA saved:"
Write-Host $OutIpa
