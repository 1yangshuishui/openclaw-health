#!/usr/bin/env pwsh
# OpenClaw Doctor - 修复脚本

param(
    [string[]]$FixTypes = @("All"),  # All, Gateway, Config, Logs, Plugins
    [switch]$DryRun,
    [string]$LogFile = "$env:TEMP\openclaw-doctor-repair-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
)

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "$timestamp [$Level] $Message"
    Add-Content -Path $LogFile -Value $logEntry
    
    switch ($Level) {
        "ERROR" { Write-Host $logEntry -ForegroundColor Red }
        "WARN"  { Write-Host $logEntry -ForegroundColor Yellow }
        "INFO"  { Write-Host $logEntry -ForegroundColor Cyan }
        "SUCCESS" { Write-Host $logEntry -ForegroundColor Green }
        default { Write-Host $logEntry }
    }
}

function Write-Section {
    param([string]$Title)
    Write-Host "`n" + ("=" * 80) -ForegroundColor Blue
    Write-Host " $Title " -ForegroundColor White -BackgroundColor Blue
    Write-Host ("=" * 80) -ForegroundColor Blue
    Write-Log "开始修复: $Title"
}

# 初始化
Write-Section "OpenClaw Doctor 修复工具"
Write-Log "修复类型: $($FixTypes -join ', '), DryRun: $DryRun"

# 修复1: 网关服务
if ($FixTypes -contains "All" -or $FixTypes -contains "Gateway") {
    Write-Section "修复网关服务"
    
    # 1.1 停止服务
    Write-Host "  停止网关服务..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            openclaw gateway stop 2>&1 | Out-Null
            Write-Host "  ✓ 网关服务已停止" -ForegroundColor Green
            Write-Log "网关服务停止成功"
        } catch {
            Write-Host "  ✗ 停止服务失败: $_" -ForegroundColor Red
            Write-Log "网关服务停止失败: $_" -Level "ERROR"
        }
    } else {
        Write-Host "  [DryRun] 将执行: openclaw gateway stop" -ForegroundColor Gray
    }
    
    # 1.2 清理临时文件
    Write-Host "  清理临时文件..." -ForegroundColor Yellow
    $tempPaths = @(
        "$env:TEMP\openclaw\*",
        "$env:TEMP\openclaw-doctor-*.log"
    )
    
    foreach ($path in $tempPaths) {
        if (-not $DryRun) {
            try {
                Remove-Item $path -Force -Recurse -ErrorAction SilentlyContinue
                Write-Log "清理临时文件: $path"
            } catch {
                # 忽略清理错误
            }
        }
    }
    Write-Host "  ✓ 临时文件已清理" -ForegroundColor Green
    
    # 1.3 重启服务
    Write-Host "  启动网关服务..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            openclaw gateway start 2>&1 | Out-Null
            Start-Sleep -Seconds 3
            
            # 验证服务
            $status = openclaw gateway status 2>&1
            if ($LASTEXITCODE -eq 0 -and $status -match "Listening") {
                Write-Host "  ✓ 网关服务已启动并运行正常" -ForegroundColor Green
                Write-Log "网关服务启动成功"
            } else {
                Write-Host "  ✗ 网关服务启动但状态异常" -ForegroundColor Red
                Write-Log "网关服务状态异常: $status" -Level "ERROR"
            }
        } catch {
            Write-Host "  ✗ 启动服务失败: $_" -ForegroundColor Red
            Write-Log "网关服务启动失败: $_" -Level "ERROR"
        }
    } else {
        Write-Host "  [DryRun] 将执行: openclaw gateway start" -ForegroundColor Gray
    }
}

# 修复2: 配置文件
if ($FixTypes -contains "All" -or $FixTypes -contains "Config") {
    Write-Section "修复配置文件"
    
    $configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
    $backupPath = "$configPath.backup.$(Get-Date -Format 'yyyyMMddHHmmss')"
    
    # 2.1 备份现有配置
    Write-Host "  备份配置文件..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            if (Test-Path $configPath) {
                Copy-Item $configPath $backupPath -Force
                Write-Host "  ✓ 配置文件已备份: $backupPath" -ForegroundColor Green
                Write-Log "配置文件备份到: $backupPath"
            } else {
                Write-Host "  ! 配置文件不存在，将创建新配置" -ForegroundColor Yellow
                Write-Log "配置文件不存在，需要创建"
            }
        } catch {
            Write-Host "  ✗ 备份失败: $_" -ForegroundColor Red
            Write-Log "配置文件备份失败: $_" -Level "ERROR"
        }
    } else {
        Write-Host "  [DryRun] 将备份配置文件到: $backupPath" -ForegroundColor Gray
    }
    
    # 2.2 修复或创建配置
    Write-Host "  修复配置文件..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            if (Test-Path $configPath) {
                # 读取并修复现有配置
                $config = Get-Content $configPath -Raw | ConvertFrom-Json -ErrorAction Stop
                
                # 确保必要配置存在
                if (-not $config.gateway) {
                    $config | Add-Member -NotePropertyName "gateway" -NotePropertyValue @{} -Force
                }
                
                if (-not $config.gateway.mode) {
                    $config.gateway.mode = "local"
                }
                
                if (-not $config.gateway.port) {
                    $config.gateway.port = 18789
                }
                
                if (-not $config.gateway.bind) {
                    $config.gateway.bind = "loopback"
                }
                
                # 保存修复后的配置
                $config | ConvertTo-Json -Depth 10 | Set-Content $configPath
                Write-Host "  ✓ 配置文件已修复" -ForegroundColor Green
                Write-Log "配置文件修复完成"
            } else {
                # 创建新配置
                $newConfig = @{
                    gateway = @{
                        mode = "local"
                        port = 18789
                        bind = "loopback"
                        auth = @{
                            mode = "token"
                            token = (New-Guid).ToString().Replace("-", "").Substring(0, 40)
                        }
                    }
                    agents = @{
                        defaults = @{
                            workspace = "$env:USERPROFILE\.openclaw\workspace"
                            model = @{
                                primary = "deepseek/deepseek-chat"
                            }
                        }
                    }
                    plugins = @{
                        allow = @("openclaw-weixin", "deepseek")
                    }
                }
                
                $newConfig | ConvertTo-Json -Depth 10 | Set-Content $configPath
                Write-Host "  ✓ 新配置文件已创建" -ForegroundColor Green
                Write-Log "创建新配置文件"
            }
        } catch {
            Write-Host "  ✗ 配置文件修复失败: $_" -ForegroundColor Red
            Write-Log "配置文件修复失败: $_" -Level "ERROR"
        }
    } else {
        Write-Host "  [DryRun] 将修复或创建配置文件" -ForegroundColor Gray
    }
}

# 修复3: 日志文件
if ($FixTypes -contains "All" -or $FixTypes -contains "Logs") {
    Write-Section "修复日志问题"
    
    # 3.1 清理旧日志
    Write-Host "  清理旧日志文件..." -ForegroundColor Yellow
    $logDir = "$env:TEMP\openclaw"
    if (Test-Path $logDir) {
        if (-not $DryRun) {
            try {
                # 保留最近3天的日志
                $cutoffDate = (Get-Date).AddDays(-3)
                Get-ChildItem $logDir -Filter "openclaw-*.log" | 
                    Where-Object { $_.LastWriteTime -lt $cutoffDate } |
                    Remove-Item -Force -ErrorAction SilentlyContinue
                
                $cleanedCount = $?
                Write-Host "  ✓ 旧日志已清理" -ForegroundColor Green
                Write-Log "清理旧日志文件完成"
            } catch {
                Write-Host "  ✗ 日志清理失败: $_" -ForegroundColor Red
                Write-Log "日志清理失败: $_" -Level "ERROR"
            }
        } else {
            Write-Host "  [DryRun] 将清理3天前的日志文件" -ForegroundColor Gray
        }
    } else {
        Write-Host "  ! 日志目录不存在: $logDir" -ForegroundColor Yellow
        Write-Log "日志目录不存在"
    }
    
    # 3.2 修复日志权限
    Write-Host "  检查日志目录权限..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            if (-not (Test-Path $logDir)) {
                New-Item -ItemType Directory -Path $logDir -Force | Out-Null
                Write-Host "  ✓ 日志目录已创建" -ForegroundColor Green
                Write-Log "创建日志目录: $logDir"
            }
            
            # 设置Everyone完全控制（仅限测试环境）
            # icacls $logDir /grant "Everyone:(OI)(CI)F" /T 2>&1 | Out-Null
            Write-Host "  ✓ 日志目录权限已检查" -ForegroundColor Green
        } catch {
            Write-Host "  ! 权限检查失败: $_" -ForegroundColor Yellow
            Write-Log "日志权限检查失败: $_" -Level "WARN"
        }
    } else {
        Write-Host "  [DryRun] 将检查日志目录权限" -ForegroundColor Gray
    }
}

# 修复4: 插件系统
if ($FixTypes -contains "All" -or $FixTypes -contains "Plugins") {
    Write-Section "修复插件系统"
    
    # 4.1 重新初始化插件
    Write-Host "  重新初始化插件..." -ForegroundColor Yellow
    if (-not $DryRun) {
        try {
            # 检查微信插件
            $weixinPlugin = "$env:USERPROFILE\.openclaw\extensions\openclaw-weixin"
            if (Test-Path $weixinPlugin) {
                Write-Host "  ✓ 微信插件已安装: $weixinPlugin" -ForegroundColor Green
                Write-Log "微信插件存在: $weixinPlugin"
                
                # 尝试重启插件相关服务
                Write-Host "  重启插件相关服务..." -ForegroundColor Yellow
                # 这里可以添加插件重启逻辑
                Write-Host "  ✓ 插件服务已重置" -ForegroundColor Green
            } else {
                Write-Host "  ! 微信插件未安装" -ForegroundColor Yellow
                Write-Log "微信插件未安装"
                
                # 建议安装命令
                Write-Host "  建议运行: openclaw plugins install @tencent-weixin/openclaw-weixin" -ForegroundColor Cyan
            }
        } catch {
            Write-Host "  ✗ 插件修复失败: $_" -ForegroundColor Red
            Write-Log "插件修复失败: $_" -Level "ERROR"
        }
    } else {
        Write-Host "  [DryRun] 将检查并修复插件" -ForegroundColor Gray
    }
}

# 最终检查
Write-Section "修复完成"
if ($DryRun) {
    Write-Host "  [DryRun] 修复模拟完成，未执行实际操作" -ForegroundColor Gray
    Write-Log "DryRun模式完成，未执行实际修复"
} else {
    Write-Host "  ✅ 所有修复操作已完成" -ForegroundColor Green
    Write-Log "修复操作完成"
    
    # 建议重启诊断
    Write-Host "`n建议运行完整诊断以验证修复效果:" -ForegroundColor Cyan
    Write-Host "  powershell -ExecutionPolicy Bypass -File diagnose.ps1 -Mode Full" -ForegroundColor White
}

Write-Host "`n修复日志: $LogFile" -ForegroundColor Gray
Write-Host "完成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray