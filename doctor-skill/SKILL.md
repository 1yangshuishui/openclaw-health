---
name: openclaw-doctor
description: OpenClaw诊断与自愈工具。自动检测OpenClaw系统问题，尝试修复，并自我重启循环直到问题解决。当用户提到"治病"、"诊断"、"修复OpenClaw"、"检查状态"、"自愈"、"自动修复"或系统出现异常时使用此skill。
---

# OpenClaw Doctor - 诊断与自愈工具

## 概述
OpenClaw Doctor是一个自动化诊断和修复工具，用于检测和解决OpenClaw系统问题。工具会独立运行，诊断问题，尝试修复，然后自我重启并再次检查，直到所有问题解决。

## 核心功能
1. **系统诊断** - 检查网关服务、配置、网络连接等
2. **自动修复** - 尝试修复常见问题
3. **自我重启** - 完成后自动重启检查循环
4. **状态报告** - 提供详细的诊断报告

## 使用方法

### 启动诊断
```bash
# 运行诊断工具
powershell -ExecutionPolicy Bypass -File scripts\doctor.ps1

# 只检查不修复
powershell -ExecutionPolicy Bypass -File scripts\doctor.ps1 -CheckOnly

# 设置最大重试次数
powershell -ExecutionPolicy Bypass -File scripts\doctor.ps1 -MaxRetries 5
```

### 诊断项目
工具会检查以下内容：
1. **网关服务状态** - openclaw gateway status
2. **网络连接** - 端口监听和连接测试
3. **配置文件** - openclaw.json配置有效性
4. **日志分析** - 最近的错误日志
5. **插件状态** - 已安装插件功能

### 自动修复
如果发现问题，工具会尝试：
1. **重启网关服务** - openclaw gateway restart
2. **修复配置** - 修正常见的配置错误
3. **清理临时文件** - 删除可能的问题文件
4. **重置插件** - 重新初始化问题插件

## 工作流程

### 标准诊断流程
1. 收集系统信息
2. 运行各项检查
3. 生成诊断报告
4. 如果发现问题，尝试修复
5. 重启工具进行验证
6. 循环直到问题解决或达到最大尝试次数

### 重启机制
工具包含自我重启逻辑：
- 修复完成后，工具会生成一个重启脚本
- 当前进程退出，重启脚本启动新诊断
- 新诊断验证修复效果
- 如果问题仍存在，继续修复循环

## 文件结构
```
openclaw-doctor/
├── SKILL.md (本文件)
├── scripts/
│   ├── diagnose.ps1 (主诊断脚本)
│   ├── repair.ps1 (修复脚本)
│   └── restart.ps1 (重启脚本)
└── references/
    ├── common-issues.md (常见问题参考)
    └── troubleshooting.md (故障排除指南)
```

## 脚本说明

### doctor.ps1
主诊断脚本（英文版，避免编码问题），执行以下操作：
1. 检查系统状态（网关、端口、配置）
2. 发现问题时尝试修复
3. 生成重启脚本并自我重启
4. 循环直到问题解决或达到最大重试次数

### repair.ps1
修复脚本，包含：
1. 服务重启逻辑
2. 配置修复
3. 文件清理
4. 权限修复

### restart.ps1
重启脚本，负责：
1. 等待当前进程结束
2. 启动新的诊断
3. 设置循环计数器

## 使用示例

### 简单诊断
```powershell
# 运行一次完整诊断
.\scripts\doctor.ps1 -MaxRetries 3
```

### 仅检查
```powershell
# 只检查不修复
.\scripts\doctor.ps1 -CheckOnly
```

### 监控模式
```powershell
# 持续监控，发现问题自动修复
.\scripts\doctor.ps1 -MaxRetries 99
```

## 输出说明
- **绿色文本**: 正常/通过
- **黄色文本**: 警告/需要注意
- **红色文本**: 错误/需要修复
- **蓝色文本**: 信息/状态更新

## 注意事项
1. 工具需要管理员权限执行某些操作
2. 重启过程中OpenClaw服务可能短暂不可用
3. 建议在业务低峰期运行
4. 工具会记录所有操作到日志文件

## 故障排除
如果工具本身出现问题：
1. 检查日志文件：`%TEMP%\openclaw-doctor.log`
2. 手动运行单个检查脚本
3. 查看引用文档中的常见问题
4. 联系系统管理员