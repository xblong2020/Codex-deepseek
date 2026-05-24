param(
    [ValidateSet("deepseek", "openai")]
    [string]$Provider
)

$ErrorActionPreference = "Stop"
$configPath = "$env:USERPROFILE\.codex\config.toml"

if (-not (Test-Path $configPath)) {
    Write-Host "[ERROR] Missing config: $configPath" -ForegroundColor Red
    exit 1
}

if (-not $Provider) {
    Write-Host "[1] DeepSeek local relay"
    Write-Host "[2] OpenAI account"
    $choice = Read-Host "Choose 1 or 2"
    if ($choice -eq "1") { $Provider = "deepseek" }
    elseif ($choice -eq "2") { $Provider = "openai" }
    else {
        Write-Host "Invalid choice." -ForegroundColor Red
        exit 1
    }
}

$config = Get-Content $configPath -Raw -Encoding UTF8

if ($Provider -eq "deepseek") {
    $settings = @{
        model_provider = "deepseek-relay"
        model = "deepseek-v4-pro"
        review_model = "deepseek-v4-flash"
        model_reasoning_effort = "xhigh"
        model_context_window = "1000000"
        model_auto_compact_token_limit = "900000"
    }
}
else {
    $settings = @{
        model_provider = "openai"
        model = "gpt-5.5"
        review_model = "gpt-5.4"
        model_reasoning_effort = "high"
        model_context_window = "1000000"
        model_auto_compact_token_limit = "900000"
    }
}

$lines = $config -split "`r?`n"
$seen = @{}
$newLines = New-Object System.Collections.Generic.List[string]

foreach ($line in $lines) {
    $trimmed = $line.TrimStart()
    $matched = $false

    foreach ($key in $settings.Keys) {
        if ($trimmed -match "^#?\s*$key\s*=") {
            if (-not $seen.ContainsKey($key)) {
                $value = $settings[$key]
                if ($value -match "^\d+$") {
                    $newLines.Add("$key = $value")
                }
                else {
                    $newLines.Add("$key = `"$value`"")
                }
                $seen[$key] = $true
            }
            $matched = $true
            break
        }
    }

    if (-not $matched) {
        $newLines.Add($line)
    }
}

foreach ($key in $settings.Keys) {
    if (-not $seen.ContainsKey($key)) {
        $value = $settings[$key]
        if ($value -match "^\d+$") {
            $newLines.Insert(0, "$key = $value")
        }
        else {
            $newLines.Insert(0, "$key = `"$value`"")
        }
    }
}

$newConfig = $newLines -join "`n"

if ($newConfig -notmatch "\[model_providers\.deepseek-relay\]") {
    $newConfig += @"

[model_providers.deepseek-relay]
name = "DeepSeek"
base_url = "http://127.0.0.1:4445/v1"
env_key = "DEEPSEEK_API_KEY"
"@
}

try {
    [System.IO.File]::WriteAllText($configPath, $newConfig, [System.Text.UTF8Encoding]::new($false))
}
catch {
    Write-Host "[ERROR] Failed to write $configPath" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "Run this command from a normal PowerShell session, or open PowerShell as Administrator." -ForegroundColor Yellow
    exit 1
}

Write-Host "Switched Codex provider to $Provider." -ForegroundColor Green
Write-Host "Restart Codex Desktop for the change to take effect." -ForegroundColor Yellow
if ($Provider -eq "deepseek") {
    Write-Host "Before opening Codex, run: .\deepseek-codex\start-deepseek.ps1" -ForegroundColor Yellow
}
