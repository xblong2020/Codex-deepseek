$ports = @(4445, 4446)
$connections = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
    Where-Object { $ports -contains $_.LocalPort }

if (-not $connections) {
    Write-Host "DeepSeek local services are not listening on 4445/4446." -ForegroundColor Yellow
    exit 0
}

$processIds = $connections | Select-Object -ExpandProperty OwningProcess -Unique

foreach ($processId in $processIds) {
    $process = Get-Process -Id $processId -ErrorAction SilentlyContinue
    if ($process) {
        Write-Host "Stopping $($process.ProcessName) PID $processId..." -ForegroundColor Yellow
        Stop-Process -Id $processId -Force
    }
}

Write-Host "Stopped DeepSeek local services." -ForegroundColor Green
