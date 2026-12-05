# Nullgram one-click builder
# Creates a GitHub repo, uploads the Nullgram files, sets your API secrets,
# starts the macOS build and downloads Fraudgram.ipa to your Desktop.

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoName = 'Nullgram'

function Step($t) { Write-Host ""; Write-Host "==> $t" -ForegroundColor Cyan }
function Fail($t) { Write-Host ""; Write-Host "ERROR: $t" -ForegroundColor Red; Read-Host "Press Enter to close"; exit 1 }

# ---------- 1. GitHub CLI ----------
Step "Checking GitHub CLI (gh)"
$gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
if (-not $gh) {
    Write-Host "GitHub CLI not found, installing it with winget..."
    winget install --id GitHub.cli -e --accept-source-agreements --accept-package-agreements
    $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
    $gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
    if (-not $gh -and (Test-Path "$env:ProgramFiles\GitHub CLI\gh.exe")) { $gh = "$env:ProgramFiles\GitHub CLI\gh.exe" }
    if (-not $gh) { Fail "Could not install GitHub CLI. Install it from https://cli.github.com and run this again." }
}
Write-Host "Using $gh"

# ---------- 2. Sign in ----------
Step "Signing in to GitHub"
$status = & $gh auth status 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    Write-Host "A browser window will open. Copy the one-time code shown here and sign in."
    & $gh auth login --hostname github.com --web --git-protocol https --scopes workflow
    if ($LASTEXITCODE -ne 0) { Fail "GitHub sign-in failed." }
} elseif ($status -notmatch 'workflow') {
    Write-Host "Extra permission needed to upload the build workflow. A browser window will open."
    & $gh auth refresh --hostname github.com --scopes workflow
    if ($LASTEXITCODE -ne 0) { Fail "Could not add the 'workflow' permission." }
}
$owner = (& $gh api user --jq .login).Trim()
if (-not $owner) { Fail "Could not read your GitHub username." }
$repo = "$owner/$RepoName"
Write-Host "Signed in as $owner"

# ---------- 3. API credentials ----------
Step "Telegram API credentials (from my.telegram.org/apps)"
do { $apiId = (Read-Host "Paste your api_id (numbers only)").Trim() } until ($apiId -match '^\d+$')
do { $apiHash = (Read-Host "Paste your api_hash (32 letters/numbers)").Trim() } until ($apiHash -match '^[0-9a-fA-F]{32}$')

# ---------- 4. Repo ----------
Step "Creating repo $repo"
& $gh repo view $repo --json name 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "Repo already exists, reusing it."
} else {
    # Public repo: GitHub's macOS build machines are free for public repos.
    # Your api_id/api_hash are stored as encrypted secrets, not in the files.
    & $gh repo create $RepoName --public --description "Nullgram - Telegram 11.10 client for iPhone"
    if ($LASTEXITCODE -ne 0) { Fail "Could not create the repo." }
    Start-Sleep -Seconds 3
}

function Put-File([string]$rel) {
    $local = Join-Path $here ($rel -replace '/', '\')
    if (-not (Test-Path $local)) { Fail "Missing file: $local (keep the script next to the Nullgram files)" }
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($local))
    $api = "repos/$repo/contents/$rel"
    $sha = (& $gh api $api --jq .sha 2>$null | Out-String).Trim()
    $body = @{ message = "Add $rel"; content = $b64 }
    if ($LASTEXITCODE -eq 0 -and $sha) { $body.sha = $sha; $body.message = "Update $rel" }
    $tmp = [IO.Path]::GetTempFileName()
    [IO.File]::WriteAllText($tmp, ($body | ConvertTo-Json -Compress))
    & $gh api -X PUT $api --input $tmp | Out-Null
    $ok = $LASTEXITCODE -eq 0
    Remove-Item $tmp -Force
    if (-not $ok) { Fail "Upload failed for $rel" }
    Write-Host "  uploaded $rel"
}

Step "Uploading Nullgram files"
Put-File 'README.md'
Put-File 'nullgram.patch'

Step "Saving API secrets"
& $gh secret set NULLGRAM_API_ID --repo $repo --body $apiId
if ($LASTEXITCODE -ne 0) { Fail "Could not set NULLGRAM_API_ID" }
& $gh secret set NULLGRAM_API_HASH --repo $repo --body $apiHash
if ($LASTEXITCODE -ne 0) { Fail "Could not set NULLGRAM_API_HASH" }

$startTime = (Get-Date).ToUniversalTime()
Put-File '.github/workflows/build.yml'

# ---------- 5. Start build ----------
Step "Starting the build"
$runId = $null
for ($i = 0; $i -lt 12 -and -not $runId; $i++) {
    Start-Sleep -Seconds 5
    $json = & $gh run list --repo $repo --workflow build.yml --limit 1 --json databaseId,createdAt 2>$null | Out-String
    if ($json.Trim().StartsWith('[')) {
        $runs = $json | ConvertFrom-Json
        if ($runs.Count -gt 0 -and ([datetime]$runs[0].createdAt).ToUniversalTime() -ge $startTime.AddSeconds(-30)) { $runId = $runs[0].databaseId }
    }
    if ($i -eq 5 -and -not $runId) { & $gh workflow run build.yml --repo $repo | Out-Null }
}
if (-not $runId) { Fail "Build didn't start. Open https://github.com/$repo/actions and click 'Run workflow'." }

$url = "https://github.com/$repo/actions/runs/$runId"
Write-Host "Build started: $url" -ForegroundColor Green
Start-Process $url
Write-Host ""
Write-Host "The first build usually takes 1-3 hours. Keep this window open to auto-download the IPA,"
Write-Host "or close it and download the 'Fraudgram-11.10' artifact from the link above later."

# ---------- 6. Wait + download ----------
& $gh run watch $runId --repo $repo --interval 60 --exit-status
if ($LASTEXITCODE -ne 0) { Fail "Build failed. Open $url, copy the red error lines and send them to Claude." }

Step "Downloading Fraudgram.ipa"
$dest = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Nullgram'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
& $gh run download $runId --repo $repo --name 'Fraudgram-11.10' --dir $dest
if ($LASTEXITCODE -ne 0) { Fail "Download failed. Get it manually from $url" }

Write-Host ""
Write-Host "Done! Fraudgram.ipa is in $dest" -ForegroundColor Green
Start-Process $dest
Read-Host "Press Enter to close"
