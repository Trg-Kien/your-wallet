$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

function Invoke-NativeStream {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [string[]]$Arguments = @()
    )

    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $FilePath @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPref
    }
    if ($exitCode -ne 0) {
        throw "$FilePath $($Arguments -join ' ') failed with exit code $exitCode"
    }
}

function Invoke-NativeCapture {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [string[]]$Arguments = @()
    )

    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $raw = & $FilePath @Arguments 2>&1
        $exitCode = $LASTEXITCODE
        $lines = @($raw | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) {
                $_.Exception.Message
            }
            else {
                [string]$_
            }
        })
        return @{
            ExitCode = $exitCode
            Lines = $lines
        }
    }
    finally {
        $ErrorActionPreference = $prevPref
    }
}

try {
    Write-Host '==> [1/5] Running flutter pub get...'
    Invoke-NativeStream -FilePath 'flutter' -Arguments @('pub', 'get')

    Write-Host '==> [2/5] Running flutter analyze --no-pub --no-fatal-infos...'
    $analyzeResult = Invoke-NativeCapture -FilePath 'flutter' -Arguments @('analyze', '--no-pub', '--no-fatal-infos')
    $analyzeResult.Lines | ForEach-Object { Write-Host $_ }
    if ($analyzeResult.ExitCode -ne 0) {
        throw "flutter analyze failed with exit code $($analyzeResult.ExitCode)"
    }
    $badIssues = @($analyzeResult.Lines | Where-Object { $_ -match '^\s*(error|warning)\s+' })
    if ($badIssues.Count -gt 0) {
        throw 'flutter analyze reported errors or warnings.'
    }

    Write-Host '==> [3/5] Running flutter test --no-pub...'
    Invoke-NativeStream -FilePath 'flutter' -Arguments @('test', '--no-pub')

    Write-Host '==> [4/5] Running Node API tests (node --test api_test/*.test.mjs)...'
    $apiTestFiles = @(Get-ChildItem -Path (Join-Path $RepoRoot 'api_test') -Filter '*.test.mjs' -File -ErrorAction SilentlyContinue)
    if ($apiTestFiles.Count -eq 0) {
        throw 'No test files found matching api_test/*.test.mjs'
    }
    $apiTestPaths = @($apiTestFiles | ForEach-Object { $_.FullName })
    Invoke-NativeStream -FilePath 'node' -Arguments (@('--test') + $apiTestPaths)

    Write-Host '==> [5/5] Running git secret-hygiene scan...'
    $prevOutputEncoding = [Console]::OutputEncoding
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    try {
        $lsFilesResult = Invoke-NativeCapture -FilePath 'git' -Arguments @('-c', 'core.quotepath=false', 'ls-files')
        if ($lsFilesResult.ExitCode -ne 0) {
            throw 'git ls-files failed'
        }
        $stagedResult = Invoke-NativeCapture -FilePath 'git' -Arguments @('-c', 'core.quotepath=false', 'diff', '--cached', '--name-only')
        if ($stagedResult.ExitCode -ne 0) {
            throw 'git diff --cached --name-only failed'
        }
    }
    finally {
        [Console]::OutputEncoding = $prevOutputEncoding
    }

    $candidateFiles = @($lsFilesResult.Lines + $stagedResult.Lines | Sort-Object -Unique)
    $forbiddenPatterns = @(
        '(^|/)\.env$',
        '(^|/)\.env\.(?!example$).+',
        '\.jks$',
        '\.keystore$',
        '(^|/)key\.properties$',
        'service-account.*\.json$',
        'firebase-adminsdk.*\.json$',
        '(^|/)\.vercel(/|$)'
    )

    foreach ($file in $candidateFiles) {
        if ([string]::IsNullOrWhiteSpace($file)) { continue }
        $normalized = $file -replace '\\', '/'
        foreach ($pattern in $forbiddenPatterns) {
            if ($normalized -match $pattern) {
                throw "Secret-hygiene violation: forbidden file tracked or staged: $normalized"
            }
        }
    }

    $excludedFromContentScan = @(
        'lib/firebase_options.dart',
        'android/app/google-services.json'
    )
    $binaryExtensions = @(
        '.png', '.jpg', '.jpeg', '.webp', '.gif', '.ico',
        '.ttf', '.otf', '.woff', '.woff2',
        '.jar', '.apk', '.aab', '.so', '.dll', '.exe', '.wasm', '.pdf'
    )
    $secretRegex = ('AI' + 'za') + '|' + ('gh' + 'o_') + '|' + ('gh' + 'p_') + '|' + ('PRIVATE ' + 'KEY')

    foreach ($file in $candidateFiles) {
        if ([string]::IsNullOrWhiteSpace($file)) { continue }
        $normalized = $file -replace '\\', '/'
        if ($excludedFromContentScan -contains $normalized) { continue }

        $fullPath = Join-Path $RepoRoot $file
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }

        $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
        if ($binaryExtensions -contains $ext) { continue }

        $content = Get-Content -LiteralPath $fullPath -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($null -eq $content) { continue }

        if ($content -match $secretRegex) {
            throw "Secret-hygiene violation: sensitive pattern found in $normalized"
        }
    }

    Write-Host 'ALL VERIFICATION CHECKS PASSED.'
}
finally {
    Pop-Location
}
