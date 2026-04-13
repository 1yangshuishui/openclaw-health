@echo off
echo.
echo ========================================
echo     小龙虾专用启动脚本
echo ========================================
echo.
echo 安全启动OpenClaw网关，不破坏现有配置
echo.
echo [1] 检查当前状态...
openclaw gateway status
echo.
echo [2] 如果未运行，则启动...
openclaw gateway start
echo.
echo [3] 启动完成！
echo.
echo 网页控制台: http://127.0.0.1:18789/
echo.
echo 提示：保持此窗口打开，网关持续运行
echo.
pause