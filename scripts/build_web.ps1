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
    $firebaseOptionsPath = Join-Path $RepoRoot 'lib\firebase_options.dart'
    if (-not (Test-Path -LiteralPath $firebaseOptionsPath -PathType Leaf)) {
        throw 'Missing lib/firebase_options.dart. Run flutterfire configure first.'
    }

    $firebaseOptionsContent = Get-Content -LiteralPath $firebaseOptionsPath -Raw -Encoding UTF8
    if ($firebaseOptionsContent -match 'DefaultFirebaseOptions have not been configured for this project yet' -or
        -not ($firebaseOptionsContent -match 'static const FirebaseOptions web\b')) {
        throw 'lib/firebase_options.dart is still an unconfigured placeholder. Run flutterfire configure first.'
    }

    $useBackendOcrStr = if ($UseBackendOcr) { 'true' } else { 'false' }
    $flutterArgs = @(
        'build',
        'web',
        '--release',
        "--dart-define=APP_ENV=$AppEnv",
        "--dart-define=USE_BACKEND_OCR=$useBackendOcrStr"
    )

    if (-not [string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
        $flutterArgs += "--dart-define=API_BASE_URL=$ApiBaseUrl"
    }
    if (-not [string]::IsNullOrWhiteSpace($GoogleServerClientId)) {
        $flutterArgs += "--dart-define=GOOGLE_SERVER_CLIENT_ID=$GoogleServerClientId"
    }

    Write-Host "==> Running flutter $($flutterArgs -join ' ')"
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & flutter @flutterArgs
        $buildExit = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPref
    }
    if ($buildExit -ne 0) {
        throw "flutter build web failed with exit code $buildExit"
    }

    $builtIndex = Join-Path $RepoRoot 'build\web\index.html'
    if (-not (Test-Path -LiteralPath $builtIndex -PathType Leaf)) {
        throw 'Expected build/web/index.html was not produced.'
    }

    Write-Host 'Flutter Web build completed: build/web/index.html'
}
finally {
    Pop-Location
}
