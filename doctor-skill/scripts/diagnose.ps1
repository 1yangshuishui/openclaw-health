#!/usr/bin/env pwsh
# OpenClaw Doctor - 主诊断脚本（简化版）

# 这是简化版本，避免复杂的字符串插值问题
# 完整版本请参考 diagnose-complex.ps1

param(
    [string]$Mode = "Full",  # Full, CheckOnly
    [int]$MaxRetries = 3,
    [switch]$Force
)

Write-Host "`n=== OpenClaw Doctor ===" -ForegroundColor Cyan
Write-Host "模式: $Mode, 最大重试: $MaxRetries" -ForegroundColor Gray

# 如果存在简化版本，使用它
$simpleScript = Join-Path $PSScriptRoot "diagnose-simple.ps1"
if (Test-Path $simpleScript) {
    Write-Host "使用简化诊断脚本..." -ForegroundColor Yellow
    
    # 构建参数
    $argsList = @()
    if ($MaxRetries -ne 3) {
        $argsList += "-MaxRetries"
        $argsList += $MaxRetries
    }
    
    # 运行简化脚本
    & $simpleScript @argsList
    exit $LASTEXITCODE
} else {
    Write-Host "错误: 找不到简化诊断脚本" -ForegroundColor Red
    Write-Host "请确保 diagnose-simple.ps1 存在" -ForegroundColor Yellow
    exit 1
}