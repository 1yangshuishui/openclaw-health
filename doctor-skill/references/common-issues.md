# OpenClaw 常见问题与解决方案

## 网关服务问题

### 1. 网关无法启动
**症状**: `openclaw gateway start` 失败或立即退出
**可能原因**:
- 端口18789被占用
- 配置文件错误
- 权限不足

**解决方案**:
```powershell
# 检查端口占用
netstat -ano | findstr :18789

# 如果被占用，终止占用进程或更改端口
# 修改配置文件中的端口
openclaw config set gateway.port 18790
```

### 2. 网关启动但无法访问
**症状**: 服务显示运行但无法访问 `http://127.0.0.1:18789`
**可能原因**:
- 防火墙阻止
- 绑定地址配置错误
- 服务未正确监听

**解决方案**:
```powershell
# 检查绑定地址
openclaw gateway status

# 如果显示loopback-only，只能本地访问
# 修改绑定地址（谨慎操作）
openclaw config set gateway.bind "0.0.0.0"

# 检查防火墙
New-NetFirewallRule -DisplayName "OpenClaw Gateway" -Direction Inbound -LocalPort 18789 -Protocol TCP -Action Allow
```

### 3. 网关频繁重启
**症状**: 网关服务不稳定，频繁崩溃重启
**可能原因**:
- 内存不足
- 配置文件损坏
- 插件冲突

**解决方案**:
```powershell
# 检查日志
Get-Content "$env:TEMP\openclaw\openclaw-*.log" -Tail 50

# 清理临时文件
Remove-Item "$env:TEMP\openclaw\*" -Force -Recurse

# 重置配置备份
openclaw config reset --keep-backup
```

## 配置文件问题

### 1. 配置文件缺失或损坏
**症状**: `Missing config. Run openclaw setup` 错误
**解决方案**:
```powershell
# 重新运行设置向导
openclaw setup

# 或手动创建基础配置
openclaw config init
```

### 2. 配置语法错误
**症状**: JSON解析错误
**解决方案**:
```powershell
# 验证JSON语法
Get-Content ~\.openclaw\openclaw.json | Test-Json

# 修复或重置配置
openclaw config repair
```

## 插件问题

### 1. 微信插件无法连接
**症状**: 微信消息收发失败
**可能原因**:
- 插件未正确安装
- 微信运行时未设置
- 权限问题

**解决方案**:
```powershell
# 重新安装插件
openclaw plugins reinstall @tencent-weixin/openclaw-weixin

# 检查插件状态
openclaw plugins list

# 设置微信运行时
openclaw config set channels.openclaw-weixin.runtime "auto"
```

### 2. 插件冲突
**症状**: 多个插件功能异常
**解决方案**:
```powershell
# 禁用所有插件
openclaw config set plugins.allow "[]"

# 逐个启用测试
openclaw config set plugins.allow '["openclaw-weixin"]'
```

## 网络问题

### 1. 本地连接正常但外部无法访问
**解决方案**:
```powershell
# 检查绑定配置
openclaw config get gateway.bind

# 如果是loopback，改为0.0.0.0（安全考虑）
openclaw config set gateway.bind "0.0.0.0"

# 配置身份验证
openclaw config set gateway.auth.mode "token"
openclaw config set gateway.auth.token (New-Guid).ToString().Replace("-","")
```

### 2. 端口被防火墙阻止
**解决方案**:
```powershell
# Windows防火墙规则
netsh advfirewall firewall add rule name="OpenClaw Gateway" dir=in action=allow protocol=TCP localport=18789

# 或者使用PowerShell
New-NetFirewallRule -DisplayName "OpenClaw" -Direction Inbound -LocalPort 18789 -Protocol TCP -Action Allow
```

## 性能问题

### 1. 内存占用过高
**解决方案**:
```powershell
# 限制日志大小
openclaw config set logging.maxSize "10MB"

# 清理旧日志
Remove-Item "$env:TEMP\openclaw\openclaw-*.log" -Force | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) }
```

### 2. 响应缓慢
**解决方案**:
```powershell
# 减少插件加载
openclaw config set plugins.allow '["openclaw-weixin"]'

# 调整网关配置
openclaw config set gateway.workers 2
```

## 诊断工具使用技巧

### 快速诊断命令
```powershell
# 检查服务状态
openclaw status

# 检查网关状态
openclaw gateway status

# 检查插件状态
openclaw plugins list

# 查看日志
openclaw logs --tail 20
```

### 自动化修复
```powershell
# 运行完整修复
.\scripts\repair.ps1 -FixTypes All

# 仅修复网关
.\scripts\repair.ps1 -FixTypes Gateway

# 模拟修复（不实际执行）
.\scripts\repair.ps1 -FixTypes All -DryRun
```

## 预防措施

### 定期维护
1. **每周检查日志**: 清理旧日志文件
2. **每月备份配置**: 备份 `~\.openclaw\openclaw.json`
3. **季度更新**: 更新OpenClaw和插件版本

### 监控建议
1. **服务状态监控**: 设置定时任务检查网关状态
2. **资源监控**: 监控内存和CPU使用情况
3. **日志监控**: 设置错误日志告警

### 备份策略
```powershell
# 备份配置
Copy-Item ~\.openclaw\openclaw.json ~\.openclaw\backup\openclaw-$(Get-Date -Format 'yyyyMMdd').json

# 备份工作空间
Compress-Archive -Path ~\.openclaw\workspace\* -DestinationPath ~\.openclaw\backup\workspace-$(Get-Date -Format 'yyyyMMdd').zip
```

## 紧急恢复

### 完全重置
```powershell
# 停止所有服务
openclaw gateway stop

# 备份重要数据
Copy-Item ~\.openclaw\workspace\memory\* ~\Documents\OpenClawBackup\ -Recurse

# 清理安装
Remove-Item ~\.openclaw\* -Recurse -Force

# 重新安装
npm install -g openclaw
openclaw setup
```

### 联系支持
如果所有方法都失败：
1. 收集日志: `$env:TEMP\openclaw\*.log`
2. 收集配置: `~\.openclaw\openclaw.json`
3. 记录错误信息
4. 联系OpenClaw支持