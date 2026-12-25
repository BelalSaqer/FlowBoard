# Pushes, builds and deploys a release of FlowBoard. Run it from the repository
# root, in Windows PowerShell 5.1 or later:
#
#     .\tool\release.ps1
#
# The security rules are left alone, unless you ask for them after a change to
# firestore.rules. The changelog says which one a release needs:
#
#     .\tool\release.ps1 -Rules Last     when the old app can't work with the
#                                        new rules
#     .\tool\release.ps1 -Rules First    when the new app can't work with the
#                                        old rules
#
# It stops at the first error. Running it again after fixing the cause is safe.

param([ValidateSet('First', 'Last')][string]$Rules)

$ErrorActionPreference = 'Stop'

$project = 'flowboard-app-7539'
# The app's site. The project's first site, flowboard-app-7539, now only
# redirects here (see firebase.json).
$site = 'https://flowboard-app.web.app/'
$firebase = "$env:APPDATA\npm\firebase.cmd"
$tags = @('v2.3.0')

# PowerShell 5.1 carries on when a program fails, so every program runs through
# this, which stops on a non-zero exit code.
function Invoke-Step([string]$name, [scriptblock]$command) {
    Write-Host "`n== $name" -ForegroundColor Cyan
    $global:LASTEXITCODE = 0
    & $command
    if ($LASTEXITCODE -ne 0) { throw "$name failed (exit code $LASTEXITCODE)." }
}

# The paths below are relative to the repository root.
if (-not ((Test-Path 'pubspec.yaml') -and (Test-Path 'firebase.json'))) {
    throw 'Run this from the repository root.'
}

# Everything needed later is here, so nothing is pushed if it can't be deployed.
if (-not (Test-Path $firebase)) { throw "The Firebase CLI isn't at $firebase." }

# A release comes from main.
$branch = Invoke-Step 'Check the branch' { git branch --show-current }
if ($branch -ne 'main') { throw "On '$branch', not on main." }

# What is built must be what is committed.
$changes = Invoke-Step 'Check the working tree' { git status --porcelain }
if ($changes) { throw "The working tree isn't clean:`n$($changes -join "`n")" }

# The tags must exist before anything is pushed.
foreach ($tag in $tags) {
    Invoke-Step "Check the tag $tag" { git rev-parse --verify --quiet "refs/tags/$tag" }
}

# Push main first, so the tags point at commits GitHub already shows on it.
Invoke-Step 'Push main' { git push origin main }

# Push the release tags listed above and no others.
foreach ($tag in $tags) {
    Invoke-Step "Push $tag" { git push origin "refs/tags/$tag" }
}

# Build the web app. This refuses a build with a Gemini key in it.
Invoke-Step 'Build the web app' { dart run tool/build_web.dart }

# Deploy the sites, and the rules before or after them. 'hosting' covers both
# hosting targets: the app and the redirect from the old address.
$parts = switch ($Rules) {
    'First' { 'firestore:rules', 'hosting' }
    'Last' { 'hosting', 'firestore:rules' }
    default { 'hosting' }
}
foreach ($part in $parts) {
    Invoke-Step "Deploy $part" { & $firebase deploy --only $part --project $project }
}

# Show how browsers may cache the live index.
$headers = Invoke-Step 'Read the live headers' { curl.exe -sS -I $site }
$status = $headers | Select-Object -First 1
if ($status -notmatch ' 200') { throw "$site answered: $status" }
$cache = $headers | Where-Object { $_ -match '^(cache-control|etag|last-modified|age|expires|x-cache):' }
$cache | ForEach-Object { Write-Host $_ }
if ($cache -match '^cache-control:.*no-cache') {
    Write-Host "`nno-cache is there: the next visit gets this version." -ForegroundColor Green
} else {
    throw 'Deployed, but no-cache is NOT in the Cache-Control header.'
}
