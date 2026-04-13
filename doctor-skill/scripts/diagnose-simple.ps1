#!/usr/bin/env pwsh
# OpenClaw Doctor - 简化诊断脚本

param(
    [int]$MaxRetries = 3
)

# 初始化
Write-Host "`n=== OpenClaw Doctor 简化版 ===" -ForegroundColor Cyan
Write-Host "开始时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray

# 读取重试计数器
$retryFile = "$env:TEMP\openclaw-doctor-retry.count"
$retryCount = 0
if (Test-Path $retryFile) {
    $retryCount = [int](Get-Content $retryFile -TotalCount 1)
    Write-Host "当前重试次数: $retryCount/$MaxRetries" -ForegroundColor Yellow
}

if ($retryCount -ge $MaxRetries) {
    Write-Host "已达到最大重试次数 ($MaxRetries)，停止诊断" -ForegroundColor Red
    Remove-Item $retryFile -ErrorAction SilentlyContinue
    exit 1
}

# 检查列表
$checks = @()
$issues = @()

# 检查1: 网关服务
Write-Host "`n[1] 检查网关服务..." -ForegroundColor White
try {
    $status = openclaw gateway status 2>&1
    if ($LASTEXITCODE -eq 0 -and $status -match "Listening") {
        Write-Host "  通过: 网关服务运行正常" -ForegroundColor Green
        $checks += @{Name="网关服务"; Passed=$true}
    } else {
        Write-Host "  失败: 网关服务异常" -ForegroundColor Red
        $checks += @{Name="网关服务"; Passed=$false}
        $issues += "网关服务异常"
    }
} catch {
    Write-Host "  错误: $_" -ForegroundColor Red
    $checks += @{Name="网关服务"; Passed=$false}
    $issues += "网关检查错误: $_"
}

# 检查2: 网络端口
Write-Host "`n[2] 检查网络端口..." -ForegroundColor White
try {
    $portTest = Test-NetConnection -ComputerName 127.0.0.1 -Port 18789 -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    if ($portTest.TcpTestSucceeded) {
        Write-Host "  通过: 端口连接正常" -ForegroundColor Green
        $checks += @{Name="网络端口"; Passed=$true}
    } else {
        Write-Host "  失败: 端口无法连接" -ForegroundColor Red
        $checks += @{Name="网络端口"; Passed=$false}
        $issues += "端口18789无法连接"
    }
} catch {
    Write-Host "  错误: $_" -ForegroundColor Red
    $checks += @{Name="网络端口"; Passed=$false}
    $issues += "端口检查错误: $_"
}

# 检查3: 配置文件
Write-Host "`n[3] 检查配置文件..." -ForegroundColor White
$configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
try {
    if (Test-Path $configPath) {
        $configContent = Get-Content $configPath -Raw
        $configJson = $configContent | ConvertFrom-Json -ErrorAction Stop
        Write-Host "  通过: 配置文件有效" -ForegroundColor Green
        $checks += @{Name="配置文件"; Passed=$true}
    } else {
        Write-Host "  失败: 配置文件不存在" -ForegroundColor Red
        $checks += @{Name="配置文件"; Passed=$false}
        $issues += "配置文件不存在"
    }
} catch {
    Write-Host "  失败: 配置文件错误 - $_" -ForegroundColor Red
    $checks += @{Name="配置文件"; Passed=$false}
    $issues += "配置文件错误: $_"
}

# 汇总结果
$passed = ($checks | Where-Object { $_.Passed -eq $true }).Count
$total = $checks.Count

Write-Host "`n=== 诊断结果 ===" -ForegroundColor Cyan
Write-Host "检查项目: $total" -ForegroundColor White
Write-Host "通过项目: $passed" -ForegroundColor Green
Write-Host "失败项目: $($total - $passed)" -ForegroundColor $(if(($total - $passed) -gt 0){"Red"}else{"White"})

if ($issues.Count -gt 0) {
    Write-Host "`n发现问题:" -ForegroundColor Yellow
    foreach ($issue in $issues) {
        Write-Host "  • $issue" -ForegroundColor Yellow
    }
}

# 处理问题
if ($issues.Count -gt 0) {
    Write-Host "`n=== 尝试修复 ===" -ForegroundColor Cyan
    
    # 修复网关服务
    if ($issues -match "网关服务") {
        Write-Host "重启网关服务..." -ForegroundColor Yellow
        try {
            openclaw gateway stop 2>&1 | Out-Null
            Start-Sleep -Seconds 2
            openclaw gateway start 2>&1 | Out-Null
            Start-Sleep -Seconds 3
            Write-Host "网关服务已重启" -ForegroundColor Green
        } catch {
            Write-Host "重启失败: $_" -ForegroundColor Red
        }
    }
    
    # 修复配置文件
    if ($issues -match "配置文件") {
        Write-Host "修复配置文件..." -ForegroundColor Yellow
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
                Write-Host "已创建基础配置文件" -ForegroundColor Green
            }
        } catch {
            Write-Host "配置文件修复失败: $_" -ForegroundColor Red
        }
    }
    
    # 增加重试计数器并重启
    $retryCount++
    Set-Content -Path $retryFile -Value $retryCount
    Write-Host "`n重试计数器: $retryCount/$MaxRetries" -ForegroundColor Yellow
    
    # 创建重启脚本
    $restartScript = @"
#!/usr/bin/env pwsh
Write-Host "OpenClaw Doctor 重启中..." -ForegroundColor Cyan
Start-Sleep -Seconds 2

# 删除自身
`$self = `"`$PSScriptRoot\doctor-restart.ps1`"
Start-Sleep -Seconds 1
if (Test-Path `$self) {
    Remove-Item `$self -Force
}

# 运行诊断
`$scriptDir = Split-Path `$MyInvocation.MyCommand.Path -Parent
`$diagnosePath = Join-Path `$scriptDir "diagnose-simple.ps1"
if (Test-Path `$diagnosePath) {
    & `$diagnosePath -MaxRetries $MaxRetries
} else {
    Write-Host "错误: 找不到诊断脚本" -ForegroundColor Red
}
"@
    
    $restartPath = "$env:TEMP\openclaw-doctor-restart.ps1"
    Set-Content -Path $restartPath -Value $restartScript
    
    Write-Host "`n准备重启诊断工具..." -ForegroundColor Yellow
    Write-Host "5秒后重启..." -ForegroundColor Cyan
    
    # 启动新进程
    Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File `"$restartPath`"" -WindowStyle Hidden
    
    # 等待然后退出
    Start-Sleep -Seconds 2
    exit 100
    
} else {
    Write-Host "`n=== 🎉 所有检查通过 ===" -ForegroundColor Green
    Write-Host "OpenClaw 状态正常，无需修复。" -ForegroundColor Green
    
    # 清理重试计数器
    if (Test-Path $retryFile) {
        Remove-Item $retryFile -ErrorAction SilentlyContinue
    }
    
    exit 0
}

Write-Host "`n完成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray