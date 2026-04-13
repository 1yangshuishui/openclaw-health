#!/usr/bin/env pwsh
# OpenClaw Doctor - 重启脚本

param(
    [string]$DiagnoseScript = "diagnose.ps1",
    [int]$DelaySeconds = 2,
    [switch]$NoExit
)

Write-Host "`n" + ("=" * 80) -ForegroundColor Blue
Write-Host " OpenClaw Doctor - 重启管理器 " -ForegroundColor White -BackgroundColor Blue
Write-Host ("=" * 80) -ForegroundColor Blue

# 获取脚本目录
$scriptDir = Split-Path $MyInvocation.MyCommand.Path -Parent
$diagnosePath = Join-Path $scriptDir $DiagnoseScript

# 检查诊断脚本是否存在
if (-not (Test-Path $diagnosePath)) {
    Write-Host "  ✗ 错误: 找不到诊断脚本" -ForegroundColor Red
    Write-Host "  路径: $diagnosePath" -ForegroundColor Yellow
    if (-not $NoExit) {
        exit 1
    }
    return
}

# 显示重启信息
Write-Host "  诊断脚本: $(Split-Path $diagnosePath -Leaf)" -ForegroundColor White
Write-Host "  重启延迟: ${DelaySeconds}秒" -ForegroundColor White
Write-Host "  当前时间: $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor White

# 延迟重启
if ($DelaySeconds -gt 0) {
    Write-Host "`n  等待系统准备..." -ForegroundColor Cyan
    for ($i = $DelaySeconds; $i -gt 0; $i--) {
        Write-Host "  $i..." -ForegroundColor Yellow -NoNewline
        Start-Sleep -Seconds 1
    }
    Write-Host "`n"
}

# 重启逻辑
Write-Host "  ↻ 启动诊断工具..." -ForegroundColor Green

# 构建参数
$arguments = @(
    "-ExecutionPolicy", "Bypass",
    "-File", "`"$diagnosePath`""
)

# 添加原始参数（除了当前脚本的参数）
$originalArgs = $MyInvocation.Line -replace '^.*restart\.ps1\s*', ''
if ($originalArgs.Trim()) {
    Write-Host "  传递参数: $originalArgs" -ForegroundColor Gray
    $arguments += $originalArgs.Split(' ', [System.StringSplitOptions]::RemoveEmptyEntries)
}

# 启动新进程
try {
    $processInfo = @{
        FilePath = "powershell.exe"
        ArgumentList = $arguments
        WorkingDirectory = $scriptDir
        WindowStyle = "Hidden"
        PassThru = $true
    }
    
    $newProcess = Start-Process @processInfo
    
    Write-Host "  ✓ 新诊断进程已启动 (PID: $($newProcess.Id))" -ForegroundColor Green
    
    # 短暂等待确保进程启动
    Start-Sleep -Seconds 1
    
    # 清理当前进程（如果需要）
    if (-not $NoExit) {
        Write-Host "  ⏳ 退出当前进程..." -ForegroundColor Cyan
        Start-Sleep -Seconds 1
        
        # 尝试删除重启脚本自身
        $selfPath = $MyInvocation.MyCommand.Path
        Start-Job -ScriptBlock {
            param($path)
            Start-Sleep -Seconds 2
            if (Test-Path $path) {
                Remove-Item $path -Force -ErrorAction SilentlyContinue
            }
        } -ArgumentList $selfPath | Out-Null
        
        Write-Host "  ✅ 重启流程完成" -ForegroundColor Green
        exit 0
    }
} catch {
    Write-Host "  ✗ 启动失败: $_" -ForegroundColor Red
    if (-not $NoExit) {
        exit 1
    }
}

# 如果设置了NoExit，不退出当前进程
if ($NoExit) {
    Write-Host "  [NoExit] 当前进程继续运行" -ForegroundColor Gray
    Write-Host "  新诊断进程在后台运行" -ForegroundColor Gray
}