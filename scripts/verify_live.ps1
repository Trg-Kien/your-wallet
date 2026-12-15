param(
    [Parameter(Mandatory = $true)]
    [string]$BaseUrl
)

$ErrorActionPreference = 'Stop'

$NormalizedBaseUrl = $BaseUrl.Trim().TrimEnd('/')
if (-not ($NormalizedBaseUrl -match '^https?://')) {
    throw "Invalid BaseUrl: $BaseUrl"
}

function Invoke-HttpCheck {
    param(
        [string]$Method,
        [string]$Url,
        [AllowNull()]
        [string]$Body = $null
    )

    $params = @{
        Method = $Method
        Uri = $Url
        UseBasicParsing = $true
        TimeoutSec = 20
    }
    if (-not [string]::IsNullOrEmpty($Body)) {
        $params['ContentType'] = 'application/json; charset=utf-8'
        $params['Body'] = [System.Text.Encoding]::UTF8.GetBytes($Body)
    }

    try {
        $resp = Invoke-WebRequest @params
        return @{
            StatusCode = [int]$resp.StatusCode
            Content = [string]$resp.Content
        }
    }
    catch [System.Net.WebException] {
        $webResp = $_.Exception.Response
        if ($null -eq $webResp) {
            throw
        }
        $httpResp = [System.Net.HttpWebResponse]$webResp
        $reader = New-Object System.IO.StreamReader($httpResp.GetResponseStream(), [System.Text.Encoding]::UTF8)
        $bodyText = $reader.ReadToEnd()
        $reader.Close()
        return @{
            StatusCode = [int]$httpResp.StatusCode
            Content = $bodyText
        }
    }
}

Write-Host "==> Checking FE root: $NormalizedBaseUrl/"
$rootResp = Invoke-HttpCheck -Method 'GET' -Url "$NormalizedBaseUrl/"
if ($rootResp.StatusCode -ne 200) {
    throw "Expected 200 on /, got $($rootResp.StatusCode)"
}
if (-not ($rootResp.Content -match 'flutter_bootstrap\.js|Your Wallet')) {
    throw 'Root HTML does not look like Flutter Web Your Wallet entry.'
}

Write-Host "==> Checking SPA rewrite: $NormalizedBaseUrl/login"
$loginResp = Invoke-HttpCheck -Method 'GET' -Url "$NormalizedBaseUrl/login"
if ($loginResp.StatusCode -ne 200) {
    throw "Expected 200 on /login SPA fallback, got $($loginResp.StatusCode)"
}

Write-Host "==> Checking GET /api/health"
$healthResp = Invoke-HttpCheck -Method 'GET' -Url "$NormalizedBaseUrl/api/health"
if ($healthResp.StatusCode -ne 200) {
    throw "Expected 200 on /api/health, got $($healthResp.StatusCode)"
}
$healthJson = $healthResp.Content | ConvertFrom-Json
if ($healthJson.ok -ne $true) {
    throw '/api/health returned ok != true'
}

Write-Host "==> Checking GET /api/config"
$configResp = Invoke-HttpCheck -Method 'GET' -Url "$NormalizedBaseUrl/api/config"
if ($configResp.StatusCode -ne 200) {
    throw "Expected 200 on /api/config, got $($configResp.StatusCode)"
}
$configJson = $configResp.Content | ConvertFrom-Json
if ($configJson.ok -ne $true) {
    throw '/api/config returned ok != true'
}

Write-Host "==> Checking POST /api/budget-summary (valid payload)"
$validSummaryBody = @{
    year = 2026
    month = 12
    totalBudgetOverride = 5000000
    budgets = @(
        @{
            categoryId = 'food'
            name = 'An'
            amount = 2000000
            month = 12
            year = 2026
            isActive = $true
        }
    )
    spentByCategoryId = @{
        food = 1800000
    }
    categoryNames = @{
        food = 'An'
    }
} | ConvertTo-Json -Depth 6

$summaryResp = Invoke-HttpCheck -Method 'POST' -Url "$NormalizedBaseUrl/api/budget-summary" -Body $validSummaryBody
if ($summaryResp.StatusCode -ne 200) {
    throw "Expected 200 on valid POST /api/budget-summary, got $($summaryResp.StatusCode)"
}
$summaryJson = $summaryResp.Content | ConvertFrom-Json
if ($summaryJson.ok -ne $true -or
    $summaryJson.summary.totalBudget -ne 5000000 -or
    $summaryJson.summary.totalSpent -ne 1800000 -or
    $summaryJson.summary.difference -ne 3200000 -or
    $summaryJson.summary.categories[0].status -ne 'nearLimit') {
    throw "Unexpected /api/budget-summary result: $($summaryResp.Content)"
}

Write-Host "==> Checking POST /api/budget-summary (invalid payload -> 400)"
$badSummaryResp = Invoke-HttpCheck -Method 'POST' -Url "$NormalizedBaseUrl/api/budget-summary" -Body '{"year":1999,"month":13}'
if ($badSummaryResp.StatusCode -ne 400) {
    throw "Expected 400 on invalid POST /api/budget-summary, got $($badSummaryResp.StatusCode)"
}

Write-Host "==> Checking POST /api/budget-summary (malformed JSON -> 400)"
$malformedJsonResp = Invoke-HttpCheck -Method 'POST' -Url "$NormalizedBaseUrl/api/budget-summary" -Body '{"year":2026,'
if ($malformedJsonResp.StatusCode -ne 400) {
    throw "Expected 400 on malformed JSON POST /api/budget-summary, got $($malformedJsonResp.StatusCode)"
}

Write-Host "==> Checking /api/ocr-receipt method & auth guards"
$ocrGetResp = Invoke-HttpCheck -Method 'GET' -Url "$NormalizedBaseUrl/api/ocr-receipt"
if ($ocrGetResp.StatusCode -ne 405) {
    throw "Expected 405 on GET /api/ocr-receipt, got $($ocrGetResp.StatusCode)"
}

$ocrPostResp = Invoke-HttpCheck -Method 'POST' -Url "$NormalizedBaseUrl/api/ocr-receipt" -Body '{}'
if ($ocrPostResp.StatusCode -notin @(401, 503)) {
    throw "Expected 401 or 503 on unauthenticated POST /api/ocr-receipt, got $($ocrPostResp.StatusCode)"
}

Write-Host "LIVE VERIFICATION PASSED FOR $NormalizedBaseUrl"
