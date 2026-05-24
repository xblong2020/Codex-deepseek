$apiKey = [Environment]::GetEnvironmentVariable("DEEPSEEK_API_KEY", "User")

if (-not $apiKey) {
    Write-Host "[ERROR] DEEPSEEK_API_KEY is not set." -ForegroundColor Red
    Write-Host "Set it first, then restart PowerShell."
    pause
    exit 1
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$relayExe = Join-Path $scriptDir "pydeps\bin\codex-relay.exe"

if (-not (Test-Path $relayExe)) {
    Write-Host "[ERROR] Missing codex-relay: $relayExe" -ForegroundColor Red
    Write-Host "Run: python -m pip install --target .\deepseek-codex\pydeps codex-relay"
    pause
    exit 1
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Codex + DeepSeek local services" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "[1/2] Starting codex-relay on 127.0.0.1:4446..." -ForegroundColor Green
$relayProcess = Start-Process `
    -FilePath $relayExe `
    -ArgumentList @("--port", "4446", "--upstream", "https://api.deepseek.com/v1", "--api-key", $apiKey) `
    -PassThru `
    -WindowStyle Hidden `
    -RedirectStandardOutput "$env:TEMP\codex-relay.out.log" `
    -RedirectStandardError "$env:TEMP\codex-relay.err.log"

Start-Sleep -Seconds 2

Write-Host "[2/2] Starting model proxy on 127.0.0.1:4445..." -ForegroundColor Green
$proxyScript = Join-Path $scriptDir "model-proxy.py"
$proxyProcess = Start-Process `
    -FilePath "python" `
    -ArgumentList "`"$proxyScript`"" `
    -PassThru `
    -WindowStyle Hidden `
    -RedirectStandardOutput "$env:TEMP\codex-proxy.out.log" `
    -RedirectStandardError "$env:TEMP\codex-proxy.err.log"

Start-Sleep -Seconds 1

Write-Host ""
Write-Host "Ready. Keep this PowerShell window open while using Codex with DeepSeek." -ForegroundColor Cyan
Write-Host "Relay logs: $env:TEMP\codex-relay.out.log / $env:TEMP\codex-relay.err.log"
Write-Host "Proxy logs: $env:TEMP\codex-proxy.out.log / $env:TEMP\codex-proxy.err.log"
Write-Host "Press any key here to stop both services." -ForegroundColor Yellow

$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

Write-Host "Stopping services..." -ForegroundColor Yellow
if ($relayProcess -and -not $relayProcess.HasExited) {
    Stop-Process -Id $relayProcess.Id -Force
}
if ($proxyProcess -and -not $proxyProcess.HasExited) {
    Stop-Process -Id $proxyProcess.Id -Force
}
Write-Host "Stopped." -ForegroundColor Green
