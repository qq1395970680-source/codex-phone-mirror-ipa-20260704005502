param(
    [string]$Repository = "",
    [string]$Branch = "main",
    [int]$TimeoutMinutes = 35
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
        "User-Agent" = "codex-phone-mirror-builder"
    }
    if ($OutFile) {
        Invoke-WebRequest -Method $Method -Uri $Url -Headers $headers -OutFile $OutFile
        return $null
    }
    if ($Body -ne $null) {
        $json = $Body | ConvertTo-Json -Depth 100 -Compress
        return Invoke-RestMethod -Method $Method -Uri $Url -Headers $headers -ContentType "application/json" -Body $json
    }
    return Invoke-RestMethod -Method $Method -Uri $Url -Headers $headers
}

function Try-GitHubApi {
    param(
        [string]$Method,
        [string]$Url,
        [string]$Token,
        [object]$Body = $null
    )
    try {
        return Invoke-GitHubApi -Method $Method -Url $Url -Token $Token -Body $Body
    } catch {
        return $null
    }
}

function Normalize-Repository {
    param([string]$Value)
    $Value = $Value.Trim()
    $Value = $Value -replace "^https://github\.com/", ""
    $Value = $Value -replace "\.git$", ""
    return $Value
}

$Token = Get-PlainToken
$viewer = Invoke-GitHubApi -Method GET -Url "https://api.github.com/user" -Token $Token
$owner = [string]$viewer.login
if (!$owner) {
    throw "Saved GitHub token is not valid for api.github.com/user."
}

if (!$Repository -and (Test-Path -LiteralPath $ConfigPath)) {
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
    $Repository = [string]$config.repository
}

if ($Repository) {
    $Repository = Normalize-Repository $Repository
}

if (!$Repository) {
    $name = "codex-phone-mirror-ipa-" + (Get-Date -Format "yyyyMMddHHmmss")
    $repo = Invoke-GitHubApi -Method POST -Url "https://api.github.com/user/repos" -Token $Token -Body @{
        name = $name
        private = $false
        auto_init = $true
        description = "Codex Mirror TrollStore IPA builder"
        has_issues = $false
        has_projects = $false
        has_wiki = $false
    }
    $Repository = [string]$repo.full_name
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $ConfigPath) | Out-Null
    @{ repository = $Repository } | ConvertTo-Json -Compress | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
} elseif ($Repository -notmatch "^[^/]+/[^/]+$") {
    throw "Repository must be owner/repo or https://github.com/owner/repo"
} else {
    Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository" -Token $Token | Out-Null
}

& (Join-Path $Root "Export-CleanRepo.ps1") -Destination $RepoDir

$ref = Try-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/git/ref/heads/$Branch" -Token $Token
$parentSha = $null
$baseTreeSha = $null
if ($ref) {
    $parentSha = [string]$ref.object.sha
    $parentCommit = Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/git/commits/$parentSha" -Token $Token
    $baseTreeSha = [string]$parentCommit.tree.sha
}

$tree = New-Object System.Collections.Generic.List[object]
$files = Get-ChildItem -LiteralPath $RepoDir -Recurse -File -Force | Where-Object {
    $_.FullName -notmatch "\\\.git\\"
}

foreach ($file in $files) {
    $relative = $file.FullName.Substring($RepoDir.Length).TrimStart("\", "/").Replace("\", "/")
    $bytes = [IO.File]::ReadAllBytes($file.FullName)
    $blob = Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/git/blobs" -Token $Token -Body @{
        content = [Convert]::ToBase64String($bytes)
        encoding = "base64"
    }
    $tree.Add(@{
        path = $relative
        mode = "100644"
        type = "blob"
        sha = [string]$blob.sha
    })
}

$treeBody = @{ tree = $tree.ToArray() }
if ($baseTreeSha) {
    $treeBody.base_tree = $baseTreeSha
}
$newTree = Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/git/trees" -Token $Token -Body $treeBody

$commitBody = @{
    message = "Build Codex Mirror IPA workflow"
    tree = [string]$newTree.sha
}
if ($parentSha) {
    $commitBody.parents = @($parentSha)
}
$commit = Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/git/commits" -Token $Token -Body $commitBody
$commitSha = [string]$commit.sha

if ($parentSha) {
    Invoke-GitHubApi -Method PATCH -Url "https://api.github.com/repos/$Repository/git/refs/heads/$Branch" -Token $Token -Body @{
        sha = $commitSha
        force = $true
    } | Out-Null
} else {
    Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/git/refs" -Token $Token -Body @{
        ref = "refs/heads/$Branch"
        sha = $commitSha
    } | Out-Null
}

try {
    Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/actions/workflows/build-trollstore-ipa.yml/dispatches" -Token $Token -Body @{
        ref = $Branch
    } | Out-Null
} catch {
    Write-Host "Workflow dispatch failed immediately. GitHub may need a moment to index the new workflow; retrying..."
    Start-Sleep -Seconds 12
    Invoke-GitHubApi -Method POST -Url "https://api.github.com/repos/$Repository/actions/workflows/build-trollstore-ipa.yml/dispatches" -Token $Token -Body @{
        ref = $Branch
    } | Out-Null
}

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
$run = $null
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 10
    $runs = Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/actions/workflows/build-trollstore-ipa.yml/runs?branch=$Branch&per_page=10" -Token $Token
    $run = $runs.workflow_runs | Where-Object { $_.head_sha -eq $commitSha } | Select-Object -First 1
    if (!$run) {
        $run = $runs.workflow_runs | Select-Object -First 1
    }
    if ($run) {
        Write-Host "Workflow run $($run.id): $($run.status) / $($run.conclusion)"
        if ($run.status -eq "completed") {
            break
        }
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

$artifacts = Invoke-GitHubApi -Method GET -Url "https://api.github.com/repos/$Repository/actions/runs/$($run.id)/artifacts" -Token $Token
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

@{
    repository = $Repository
    commit = $commitSha
    run_id = $run.id
    artifact_id = $artifact.id
    ipa = $OutIpa
} | ConvertTo-Json -Compress | Set-Content -LiteralPath (Join-Path $Root "github-api-build-result.json") -Encoding UTF8

Write-Host "IPA saved:"
Write-Host $OutIpa
