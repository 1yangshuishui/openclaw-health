#!/usr/bin/env pwsh
# OpenClaw Doctor - ASCII safe version

param(
    [int]$MaxRetries = 3,
    [switch]$CheckOnly
)

# Colors
$Green = "Green"
$Red = "Red" 
$Yellow = "Yellow"
$Cyan = "Cyan"
$Gray = "Gray"
$White = "White"

# Initialize
Write-Host "`n=== OpenClaw Doctor ===" -ForegroundColor $Cyan
Write-Host "Start time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor $Gray
Write-Host "Max retries: $MaxRetries, Check only: $CheckOnly" -ForegroundColor $Gray

# Retry counter
$retryFile = "$env:TEMP\openclaw-doctor-retry.count"
$retryCount = 0
if (Test-Path $retryFile) {
    $retryCount = [int](Get-Content $retryFile -TotalCount 1)
    Write-Host "Current retry: $retryCount/$MaxRetries" -ForegroundColor $Yellow
}

if ($retryCount -ge $MaxRetries) {
    Write-Host "Max retries reached ($MaxRetries), stopping" -ForegroundColor $Red
    Remove-Item $retryFile -ErrorAction SilentlyContinue
    exit 1
}

# Check results
$passedChecks = 0
$totalChecks = 0
$issues = @()

# Check 1: Gateway service
Write-Host "`n[1] Checking gateway service..." -ForegroundColor $White
$totalChecks++
try {
    $status = openclaw gateway status 2>&1
    if ($LASTEXITCODE -eq 0 -and $status -match "Listening") {
        Write-Host "  PASS: Gateway service is running" -ForegroundColor $Green
        $passedChecks++
    } else {
        Write-Host "  FAIL: Gateway service issue" -ForegroundColor $Red
        $issues += "Gateway service not running properly"
    }
} catch {
    Write-Host "  ERROR: $_" -ForegroundColor $Red
    $issues += "Gateway check error: $_"
}

# Check 2: Network port
Write-Host "`n[2] Checking network port..." -ForegroundColor $White
$totalChecks++
try {
    $portTest = Test-NetConnection -ComputerName 127.0.0.1 -Port 18789 -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    if ($portTest.TcpTestSucceeded) {
        Write-Host "  PASS: Port 18789 is accessible" -ForegroundColor $Green
        $passedChecks++
    } else {
        Write-Host "  FAIL: Port 18789 not accessible" -ForegroundColor $Red
        $issues += "Port 18789 not accessible"
    }
} catch {
    Write-Host "  ERROR: $_" -ForegroundColor $Red
    $issues += "Port check error: $_"
}

# Check 3: Config file
Write-Host "`n[3] Checking config file..." -ForegroundColor $White
$totalChecks++
$configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
try {
    if (Test-Path $configPath) {
        $configContent = Get-Content $configPath -Raw
        $configJson = $configContent | ConvertFrom-Json -ErrorAction Stop
        Write-Host "  PASS: Config file is valid JSON" -ForegroundColor $Green
        $passedChecks++
    } else {
        Write-Host "  FAIL: Config file not found" -ForegroundColor $Red
        $issues += "Config file not found at $configPath"
    }
} catch {
    Write-Host "  FAIL: Config file error - $_" -ForegroundColor $Red
    $issues += "Config file error: $_"
}

# Summary
Write-Host "`n=== Summary ===" -ForegroundColor $Cyan
Write-Host "Total checks: $totalChecks" -ForegroundColor $White
Write-Host "Passed: $passedChecks" -ForegroundColor $Green
Write-Host "Failed: $($totalChecks - $passedChecks)" -ForegroundColor $(if(($totalChecks - $passedChecks) -gt 0){$Red}else{$White})

if ($issues.Count -gt 0) {
    Write-Host "`nIssues found:" -ForegroundColor $Yellow
    foreach ($issue in $issues) {
        Write-Host "  * $issue" -ForegroundColor $Yellow
    }
}

# Handle issues
if ($issues.Count -gt 0 -and -not $CheckOnly) {
    Write-Host "`n=== Attempting repair ===" -ForegroundColor $Cyan
    
    # Repair gateway if needed
    if ($issues -match "Gateway") {
        Write-Host "Restarting gateway service..." -ForegroundColor $Yellow
        try {
            openclaw gateway stop 2>&1 | Out-Null
            Start-Sleep -Seconds 2
            openclaw gateway start 2>&1 | Out-Null
            Start-Sleep -Seconds 3
            Write-Host "Gateway service restarted" -ForegroundColor $Green
        } catch {
            Write-Host "Restart failed: $_" -ForegroundColor $Red
        }
    }
    
    # Repair config if needed
    if ($issues -match "Config") {
        Write-Host "Repairing config file..." -ForegroundColor $Yellow
        try {
            if (-not (Test-Path $configPath)) {
                $basicConfig = @{
                    gateway = @{
                        mode = "local"
                        port = 18789
                        bind = "loopback"
                    }
                }
                $basicConfig | ConvertTo-Json -Depth 5 | Set-Content $configPath
                Write-Host "Basic config file created" -ForegroundColor $Green
            }
        } catch {
            Write-Host "Config repair failed: $_" -ForegroundColor $Red
        }
    }
    
    # Increment retry counter
    $retryCount++
    Set-Content -Path $retryFile -Value $retryCount
    Write-Host "`nRetry counter: $retryCount/$MaxRetries" -ForegroundColor $Yellow
    
    # Create restart script
    $restartScript = @'
#!/usr/bin/env pwsh
Write-Host "OpenClaw Doctor restarting..." -ForegroundColor Cyan
Start-Sleep -Seconds 2

# Delete self
$self = "$PSScriptRoot\doctor-restart.ps1"
Start-Sleep -Seconds 1
if (Test-Path $self) {
    Remove-Item $self -Force
}

# Run diagnosis
$scriptDir = Split-Path $MyInvocation.MyCommand.Path -Parent
$doctorPath = Join-Path $scriptDir "doctor.ps1"
if (Test-Path $doctorPath) {
    & $doctorPath -MaxRetries {MaxRetries} {CheckOnlyFlag}
} else {
    Write-Host "Error: Doctor script not found" -ForegroundColor Red
}
'@
    
    # Replace placeholders
    $restartScript = $restartScript -replace '{MaxRetries}', $MaxRetries
    $checkOnlyFlag = if ($CheckOnly) { '-CheckOnly' } else { '' }
    $restartScript = $restartScript -replace '{CheckOnlyFlag}', $checkOnlyFlag
    
    $restartPath = "$env:TEMP\openclaw-doctor-restart.ps1"
    Set-Content -Path $restartPath -Value $restartScript -Encoding UTF8
    
    Write-Host "`nPreparing to restart doctor..." -ForegroundColor $Yellow
    Write-Host "Will restart in 5 seconds..." -ForegroundColor $Cyan
    
    # Start new process
    Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File `"$restartPath`"" -WindowStyle Hidden
    
    # Wait and exit
    Start-Sleep -Seconds 2
    exit 100
    
} elseif ($issues.Count -gt 0) {
    Write-Host "`n=== Issues found (CheckOnly mode) ===" -ForegroundColor $Yellow
    Write-Host "Run without -CheckOnly to attempt repairs" -ForegroundColor $Yellow
    exit 1
} else {
    Write-Host "`n=== SUCCESS: All checks passed ===" -ForegroundColor $Green
    Write-Host "OpenClaw is healthy, no repairs needed." -ForegroundColor $Green
    
    # Clean up retry counter
    if (Test-Path $retryFile) {
        Remove-Item $retryFile -ErrorAction SilentlyContinue
    }
    
    exit 0
}

Write-Host "`nEnd time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor $Gray