@echo off
echo ========================================
echo   小龙虾治疗机制重启器 - 启动程序
echo ========================================
echo.
echo 正在启动恢复工具...
echo.

REM 设置编码为UTF-8
chcp 65001 > nul

REM 检查是否以管理员身份运行
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [警告] 建议以管理员身份运行此程序
    echo 右键点击 -> "以管理员身份运行"
    echo.
    pause
)

REM 运行PowerShell脚本
powershell -ExecutionPolicy Bypass -File "%~dp0小龙虾治疗机制重启器.ps1"

echo.
echo ========================================
echo   程序执行完成
echo ========================================
echo.
pause