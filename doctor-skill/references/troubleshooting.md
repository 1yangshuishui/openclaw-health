# OpenClaw 故障排除指南

## 诊断流程

### 第一步：基础检查
1. **检查服务状态**
   ```powershell
   openclaw gateway status
   ```
   - 预期: 显示"Listening"和端口信息
   - 问题: 服务未运行或状态异常

2. **检查网络连接**
   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 18789
   ```
   - 预期: TcpTestSucceeded = True
   - 问题: 端口未监听或防火墙阻止

3. **检查配置文件**
   ```powershell
   Test-Path ~\.openclaw\openclaw.json
   Get-Content ~\.openclaw\openclaw.json | Select-Object -First 5
   ```
   - 预期: 文件存在且为有效JSON
   - 问题: 文件缺失或格式错误

### 第二步：详细诊断
4. **检查日志文件**
   ```powershell
   # 查看最新日志
   Get-Content "$env:TEMP\openclaw\openclaw-$(Get-Date -Format 'yyyy-MM-dd').log" -Tail 20
   
   # 搜索错误
   Select-String -Path "$env:TEMP\openclaw\*.log" -Pattern "ERROR|FATAL|failed" -Last 10
   ```

5. **检查插件状态**
   ```powershell
   # 查看已安装插件
   openclaw plugins list
   
   # 检查插件目录
   Get-ChildItem ~\.openclaw\extensions\ -Directory
   ```

6. **检查系统资源**
   ```powershell
   # 内存使用
   Get-Process | Where-Object {$_.ProcessName -match "node"} | Select-Object Name, PM, CPU
   
   # 端口占用
   netstat -ano | findstr :18789
   ```

### 第三步：问题分类

#### A类问题：服务无法启动
**症状**:
- `openclaw gateway start` 立即退出
- 服务状态显示未运行

**可能原因**:
1. 端口冲突
2. 配置文件错误
3. 权限不足
4. 依赖缺失

**解决方案**:
```powershell
# 1. 检查端口冲突
$port = 18789
$process = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -First 1
if ($process) {
    Write-Host "端口被进程 $process 占用" -ForegroundColor Red
    Stop-Process -Id $process -Force -ErrorAction SilentlyContinue
}

# 2. 验证配置文件
try {
    $config = Get-Content ~\.openclaw\openclaw.json -Raw | ConvertFrom-Json
    Write-Host "配置文件有效" -ForegroundColor Green
} catch {
    Write-Host "配置文件错误: $_" -ForegroundColor Red
    # 恢复默认配置
    openclaw config init
}

# 3. 以管理员身份运行
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "建议以管理员身份运行" -ForegroundColor Yellow
}

# 4. 重新安装依赖
npm install -g openclaw
```

#### B类问题：服务运行但无法访问
**症状**:
- 服务显示运行但无法连接
- 浏览器访问显示连接拒绝
- 其他设备无法访问

**可能原因**:
1. 绑定地址限制
2. 防火墙阻止
3. 服务未正确监听

**解决方案**:
```powershell
# 1. 检查绑定配置
$config = Get-Content ~\.openclaw\openclaw.json -Raw | ConvertFrom-Json
$bind = $config.gateway.bind
Write-Host "绑定地址: $bind" -ForegroundColor Cyan

# loopback: 只能本地访问 (127.0.0.1)
# 0.0.0.0: 所有网络接口

# 2. 检查防火墙
# 临时关闭防火墙测试（仅测试）
# Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled False

# 或添加防火墙规则
New-NetFirewallRule -DisplayName "OpenClaw Gateway" -Direction Inbound -LocalPort 18789 -Protocol TCP -Action Allow

# 3. 验证监听
$listening = netstat -an | findstr ":18789" | findstr "LISTENING"
if ($listening) {
    Write-Host "服务正在监听端口" -ForegroundColor Green
} else {
    Write-Host "服务未监听端口" -ForegroundColor Red
}
```

#### C类问题：功能异常
**症状**:
- 网页界面加载但功能异常
- 插件不工作
- 消息无法收发

**可能原因**:
1. 插件配置错误
2. 运行时问题
3. 权限问题

**解决方案**:
```powershell
# 1. 检查插件配置
$config = Get-Content ~\.openclaw\openclaw.json -Raw | ConvertFrom-Json
if ($config.plugins -and $config.plugins.entries) {
    foreach ($plugin in $config.plugins.entries.PSObject.Properties) {
        Write-Host "$($plugin.Name): $($plugin.Value.enabled)" -ForegroundColor $(if($plugin.Value.enabled){"Green"}else{"Yellow"})
    }
}

# 2. 重新初始化插件
openclaw plugins reinstall @tencent-weixin/openclaw-weixin

# 3. 检查运行时
# 微信插件需要设置运行时
openclaw config set channels.openclaw-weixin.runtime "auto"
```

#### D类问题：性能问题
**症状**:
- 响应缓慢
- 内存占用高
- 频繁崩溃

**可能原因**:
1. 资源不足
2. 内存泄漏
3. 配置不当

**解决方案**:
```powershell
# 1. 监控资源使用
Get-Process | Where-Object {$_.Name -match "node"} | Format-Table Name, @{Name="PM(MB)";Expression={[math]::Round($_.PM/1MB,2)}}, CPU -AutoSize

# 2. 调整配置
# 减少工作线程
openclaw config set gateway.workers 2

# 限制日志大小
openclaw config set logging.maxSize "10MB"

# 3. 定期重启
# 创建计划任务每天重启
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-Command `"openclaw gateway restart`""
$trigger = New-ScheduledTaskTrigger -Daily -At "03:00"
Register-ScheduledTask -TaskName "OpenClaw Daily Restart" -Action $action -Trigger $trigger -Description "Daily restart of OpenClaw gateway"
```

### 第四步：高级调试

#### 启用详细日志
```powershell
# 临时启用调试日志
$env:DEBUG = "openclaw:*"
openclaw gateway start

# 或修改配置
openclaw config set logging.level "debug"
```

#### 检查WebSocket连接
```powershell
# 测试WebSocket连接
$wsTest = @'
$url = "ws://127.0.0.1:18789/ws"
try {
    $ws = New-Object System.Net.WebSockets.ClientWebSocket
    $cancellation = New-Object System.Threading.CancellationTokenSource
    $connection = $ws.ConnectAsync([Uri]$url, $cancellation.Token)
    $connection.Wait(5000)
    if ($connection.Status -eq "RanToCompletion") {
        Write-Host "WebSocket连接成功" -ForegroundColor Green
        $ws.Dispose()
    } else {
        Write-Host "WebSocket连接失败" -ForegroundColor Red
    }
} catch {
    Write-Host "WebSocket测试失败: $_" -ForegroundColor Red
}
'@

Invoke-Expression $wsTest
```

#### 检查API端点
```powershell
# 测试REST API
try {
    $response = Invoke-RestMethod -Uri "http://127.0.0.1:18789/api/status" -TimeoutSec 3
    Write-Host "API响应正常" -ForegroundColor Green
    $response | ConvertTo-Json -Depth 2
} catch {
    Write-Host "API测试失败: $_" -ForegroundColor Red
}
```

### 第五步：问题上报

#### 收集诊断信息
```powershell
# 生成诊断报告
$reportPath = "$env:TEMP\openclaw-diagnostic-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"

@"
=== OpenClaw 诊断报告 ===
生成时间: $(Get-Date)

1. 系统信息:
OS: $([System.Environment]::OSVersion.VersionString)
PowerShell: $($PSVersionTable.PSVersion)
Node.js: $(node --version)
OpenClaw: $(openclaw --version)

2. 服务状态:
$(openclaw gateway status 2>&1)

3. 网络检查:
$(Test-NetConnection -ComputerName 127.0.0.1 -Port 18789 2>&1)

4. 配置文件摘要:
$(if (Test-Path ~\.openclaw\openclaw.json) {
    $config = Get-Content ~\.openclaw\openclaw.json -Raw | ConvertFrom-Json
    "配置文件存在，大小: $( (Get-Item ~\.openclaw\openclaw.json).Length / 1KB ) KB"
    "网关模式: $($config.gateway.mode)"
    "绑定地址: $($config.gateway.bind)"
    "端口: $($config.gateway.port)"
} else {
    "配置文件不存在"
})

5. 最近日志错误（最后10行）:
$(Select-String -Path "$env:TEMP\openclaw\*.log" -Pattern "ERROR|FATAL" -Last 10 2>&1)

=== 报告结束 ===
"@ | Out-File -FilePath $reportPath -Encoding UTF8

Write-Host "诊断报告已保存: $reportPath" -ForegroundColor Green
```

#### 联系支持时需要提供的信息
1. 诊断报告文件
2. 错误截图
3. 复现步骤
4. 期望行为与实际行为

## 预防性维护

### 每日检查
```powershell
# 快速健康检查
& "$PSScriptRoot\diagnose.ps1" -Mode CheckOnly
```

### 每周维护
```powershell
# 清理日志
Remove-Item "$env:TEMP\openclaw\openclaw-*.log" -Force | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) }

# 备份配置
Copy-Item ~\.openclaw\openclaw.json ~\.openclaw\backup\openclaw-$(Get-Date -Format 'yyyyMMdd').json
```

### 每月维护
```powershell
# 更新软件
npm update -g openclaw

# 更新插件
openclaw plugins update --all

# 运行完整诊断
& "$PSScriptRoot\diagnose.ps1" -Mode Full
```

## 紧急恢复流程

### 情况1：完全无法启动
```powershell
# 1. 停止所有相关进程
Get-Process | Where-Object { $_.ProcessName -match "node|openclaw" } | Stop-Process -Force

# 2. 清理临时文件
Remove-Item "$env:TEMP\openclaw\*" -Recurse -Force

# 3. 备份当前配置
Copy-Item ~\.openclaw\openclaw.json ~\.openclaw\openclaw.json.backup.emergency

# 4. 重置配置
Remove-Item ~\.openclaw\openclaw.json -Force
openclaw config init

# 5. 重新启动
openclaw gateway start
```

### 情况2：数据损坏
```powershell
# 1. 备份工作空间
Compress-Archive -Path ~\.openclaw\workspace\* -DestinationPath ~\Documents\OpenClawBackup\workspace-emergency.zip

# 2. 重置工作空间
Remove-Item ~\.openclaw\workspace\* -Recurse -Force

# 3. 恢复基本文件
Copy-Item ~\Documents\OpenClawBackup\workspace-emergency.zip\memory\* ~\.openclaw\workspace\memory\ -Recurse -Force

# 4. 重启服务
openclaw gateway restart
```

### 情况3：安全事件
```powershell
# 1. 立即停止服务
openclaw gateway stop

# 2. 断开网络
Disable-NetAdapter -Name "*" -Confirm:$false

# 3. 收集证据
Copy-Item ~\.openclaw\openclaw.json ~\Evidence\
Copy-Item "$env:TEMP\openclaw\*.log" ~\Evidence\

# 4. 联系安全团队
# 提供收集的证据文件
```