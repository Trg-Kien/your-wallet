param(
    [string]$AppEnv = 'production',
    [string]$ApiBaseUrl = '',
    [string]$GoogleServerClientId = '',
    [bool]$UseBackendOcr = $false
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    $buildScript = Join-Path $PSScriptRoot 'build_web.ps1'
    $verifyLiveScript = Join-Path $PSScriptRoot 'verify_live.ps1'

    Write-Host '==> [1/3] Building Flutter Web bundle...'
    & $buildScript `
        -AppEnv $AppEnv `
        -ApiBaseUrl $ApiBaseUrl `
        -GoogleServerClientId $GoogleServerClientId `
        -UseBackendOcr $UseBackendOcr

    Write-Host '==> [2/3] Deploying Flutter Web + /api/* bundle to Vercel production...'
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $rawDeployOutput = & vercel deploy --prod --yes 2>&1
        $deployExit = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPref
    }

    $deployLines = @($rawDeployOutput | ForEach-Object {
        if ($_ -is [System.Management.Automation.ErrorRecord]) {
            $_.Exception.Message
        }
        else {
            [string]$_
        }
    })
    $deployLines | ForEach-Object { Write-Host $_ }
    if ($deployExit -ne 0) {
        throw "vercel deploy --prod --yes failed with exit code $deployExit"
    }

    $urlMatches = @($deployLines | ForEach-Object {
        $m = [regex]::Match($_, 'https://[^\s"''<>,`]+')
        if ($m.Success) { $m.Value.TrimEnd('/') }
    } | Where-Object { $_ })

    $appUrls = @($urlMatches | Where-Object { $_ -notmatch '^https://vercel\.com/' -and $_ -notmatch '^https://api\.vercel\.com/' })
    if ($appUrls.Count -gt 0) {
        $deployUrl = $appUrls[-1]
    } elseif ($urlMatches.Count -gt 0) {
        $deployUrl = $urlMatches[-1]
    } else {
        throw 'Could not extract deployment URL from vercel deploy output.'
    }
    Write-Host "==> [3/3] Verifying live deployment at $deployUrl ..."
    & $verifyLiveScript -BaseUrl $deployUrl

    Write-Host "Vercel production deployment & live verification succeeded: $deployUrl"
}
finally {
    Pop-Location
}
