# OpenClaw Health - 诊断与自愈工具套件

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![OpenClaw Version](https://img.shields.io/badge/OpenClaw-2026.4.11-blue)](https://openclaw.ai)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-lightgrey)](https://www.microsoft.com/windows)

一套为OpenClaw设计的自动化诊断、修复和恢复工具，确保你的AI助手100%可靠运行。

## ✨ 特性亮点

### 🔧 **OpenClaw Doctor** - 智能诊断技能
- **自动检测**：全面检查网关、配置、网络、插件状态
- **智能修复**：自动修复常见问题，无需手动干预
- **循环自愈**：自我重启验证，确保问题彻底解决
- **详细报告**：彩色输出，清晰展示问题与解决方案

### 🦞 **小龙虾治疗重启器** - 100%恢复保证
- **四级恢复机制**：从简单重启到完全重装的渐进方案
- **"我一定可以"理念**：设计上保证总能恢复系统
- **一键操作**：批处理+PowerScript，简单易用
- **桌面友好**：直接放在桌面，随时可用

## 📦 包含组件

### 1. OpenClaw Doctor Skill
安装在OpenClaw技能目录的专业诊断工具：

```
openclaw-health/
├── doctor-skill/              # OpenClaw技能完整包
│   ├── SKILL.md              # 技能文档
│   ├── scripts/              # 诊断脚本
│   │   ├── doctor.ps1        # 主诊断脚本（英文）
│   │   ├── repair.ps1        # 修复脚本
│   │   └── restart.ps1       # 重启脚本
│   └── references/           # 参考文档
│       ├── common-issues.md  # 常见问题
│       └── troubleshooting.md # 故障排除
```

### 2. 小龙虾治疗重启器
独立的桌面恢复工具：

```
openclaw-health/
└── restart-tools/            # 桌面恢复工具
    ├── crayfish-healer.ps1   # 主治疗脚本（PowerShell）
    ├── crayfish-restart.bat  # 重启批处理
    └── run-crayfish-healer.bat # 一键启动器
```

## 🚀 快速开始

### 方式一：安装OpenClaw Doctor Skill
```bash
# 1. 复制skill到OpenClaw技能目录
cp -r doctor-skill ~/.agents/skills/openclaw-doctor/

# 2. 在OpenClaw中启用技能
# 下次启动OpenClaw时会自动加载
```

### 方式二：使用桌面重启工具
1. 将 `restart-tools/` 中的文件复制到桌面
2. 双击 `run-crayfish-healer.bat` 运行
3. 按照提示选择恢复级别

### 方式三：直接运行诊断
```powershell
# 运行完整诊断修复
powershell -ExecutionPolicy Bypass -File doctor-skill/scripts/doctor.ps1

# 只检查不修复
powershell -ExecutionPolicy Bypass -File doctor-skill/scripts/doctor.ps1 -CheckOnly

# 设置最大重试次数
powershell -ExecutionPolicy Bypass -File doctor-skill/scripts/doctor.ps1 -MaxRetries 5
```

## 🔍 工作原理

### OpenClaw Doctor 诊断流程
```
收集系统信息 → 运行健康检查 → 发现问题 → 尝试修复 → 重启验证 → 循环直到解决
```

**检查项目包括：**
- ✅ 网关服务状态
- ✅ 网络端口监听
- ✅ 配置文件有效性
- ✅ 插件功能状态
- ✅ 日志错误分析
- ✅ 权限与依赖检查

### 小龙虾重启器恢复级别
```
Level 1: 重启OpenClaw服务（最快）
Level 2: 修复配置文件
Level 3: 重新安装插件
Level 4: 完全重装OpenClaw（最彻底）
```

## 📋 使用场景

### 🤖 适合谁使用？
- **OpenClaw用户**：希望系统更稳定可靠
- **开发者**：需要调试OpenClaw问题
- **系统管理员**：维护多台OpenClaw实例
- **AI爱好者**：喜欢折腾但怕系统崩溃

### 🎯 什么时候使用？
- OpenClaw网页版无法访问
- 网关服务意外停止
- 插件加载失败
- 配置文件损坏
- 网络连接问题
- 定期系统健康检查

## 🛠️ 技术细节

### 系统要求
- **操作系统**：Windows 10/11, Windows Server 2016+
- **OpenClaw版本**：2026.4.11 或更高
- **PowerShell**：5.1 或更高版本
- **权限**：部分操作需要管理员权限

### 安全说明
1. 工具只操作OpenClaw相关文件和服务
2. 不会修改系统关键组件
3. 所有操作都有日志记录
4. 可随时中断，不会造成系统损坏

### 文件位置
```
# OpenClaw Doctor 日志
%TEMP%\openclaw-doctor.log

# 小龙虾重启器日志
桌面\crayfish-healer.log
```

## 🤝 贡献指南

欢迎提交Issue和Pull Request！

1. Fork 本仓库
2. 创建功能分支 (`git checkout -b feature/awesome-feature`)
3. 提交更改 (`git commit -m 'Add awesome feature'`)
4. 推送到分支 (`git push origin feature/awesome-feature`)
5. 开启Pull Request

### 开发说明
- 保持代码简洁，添加注释
- 更新相关文档
- 测试你的修改
- 遵循现有代码风格

## 📄 许可证

本项目基于 MIT 许可证开源 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 🙏 致谢

感谢 [OpenClaw](https://openclaw.ai) 团队创造了优秀的AI助手平台。

特别感谢所有测试者和贡献者，让这些工具更加完善可靠。

---

**💡 温馨提示**
> 这些工具设计为"最后的安全网"，即使OpenClaw出现严重问题，也能帮你恢复系统。
> 但最好的状态是永远不需要使用它们！ 😊

**🚨 紧急情况？**
> 如果工具无法解决问题，请访问：
> - [OpenClaw官方文档](https://docs.openclaw.ai)
> - [OpenClaw Discord社区](https://discord.com/invite/clawd)
> - 提交Issue到本仓库