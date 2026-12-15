param(
    [switch]$IncludeStorage
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    $requiredFiles = @(
        '.firebaserc',
        'firebase.json',
        'firestore.rules',
        'firestore.indexes.json'
    )
    if ($IncludeStorage) {
        $requiredFiles += 'storage.rules'
    }

    foreach ($relPath in $requiredFiles) {
        $fullPath = Join-Path $RepoRoot $relPath
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Missing required Firebase configuration file: $relPath"
        }
    }

    $targets = if ($IncludeStorage) { 'firestore,storage' } else { 'firestore' }
    Write-Host "==> Deploying Firebase targets: $targets ..."
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & firebase deploy --only $targets
        $deployExit = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPref
    }
    if ($deployExit -ne 0) {
        throw "firebase deploy --only $targets failed with exit code $deployExit"
    }

    Write-Host "Firebase deployment completed ($targets)."
}
finally {
    Pop-Location
}
