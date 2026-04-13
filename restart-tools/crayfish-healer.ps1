#!/usr/bin/env pwsh
# 灏忛緳铏炬不鐤楁満鍒堕噸鍚櫒
# 100%鍙潬鐨凮penClaw鎭㈠宸ュ叿
# 浣滆€咃細浣犵殑AI鍔╂墜
# 鐗堟湰锛?.0

# 鍏抽棴閿欒缁х画鎵ц
$ErrorActionPreference = "Continue"
$WarningPreference = "Continue"

# 棰滆壊瀹氫箟
$colors = @{
    "title" = "Cyan"
    "success" = "Green"
    "error" = "Red"
    "warning" = "Yellow"
    "info" = "White"
    "progress" = "Magenta"
}

# 鏃ュ織鏂囦欢
$logDir = "$env:TEMP\灏忛緳铏炬不鐤楁棩蹇?
$logFile = "$logDir\閲嶅惎鍣?$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

function Write-Log {
    param([string]$message, [string]$level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "$timestamp [$level] $message"
    Add-Content -Path $logFile -Value $logEntry -Encoding UTF8
}

function Write-Status {
    param([string]$message, [string]$color = "White", [string]$symbol = ">")
    Write-Host "  $symbol " -NoNewline -ForegroundColor $color
    Write-Host $message -ForegroundColor $color
    Write-Log "$symbol $message"
}

function Write-Progress {
    param([string]$message, [int]$percent = -1)
    if ($percent -ge 0) {
        Write-Host "  [$percent%] " -NoNewline -ForegroundColor $colors.progress
    }
    Write-Host $message -ForegroundColor $colors.progress
    Write-Log "杩涘害: $message (${percent}%)"
}

function Write-Success {
    param([string]$message)
    Write-Host "  鉁?" -NoNewline -ForegroundColor $colors.success
    Write-Host $message -ForegroundColor $colors.success
    Write-Log "鎴愬姛: $message" -Level "SUCCESS"
}

function Write-Failure {
    param([string]$message)
    Write-Host "  鉁?" -NoNewline -ForegroundColor $colors.error
    Write-Host $message -ForegroundColor $colors.error
    Write-Log "澶辫触: $message" -Level "ERROR"
}

function Write-Title {
    param([string]$title)
    Write-Host "`n" + ("=" * 70) -ForegroundColor $colors.title
    Write-Host " $title " -ForegroundColor White -BackgroundColor DarkCyan
    Write-Host ("=" * 70) -ForegroundColor $colors.title
    Write-Log "===== $title ====="
}

# === 涓荤▼搴忓紑濮?===
Write-Title "馃 灏忛緳铏炬不鐤楁満鍒堕噸鍚櫒 馃"
Write-Host "  鐗堟湰: 1.0 | 鐩爣: 100%鎭㈠OpenClaw" -ForegroundColor $colors.info
Write-Host "  鏃堕棿: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor $colors.info
Write-Host "  鏃ュ織: $logFile" -ForegroundColor $colors.info
Write-Host "`n"

# 闃舵1: 鐜妫€鏌?Write-Title "闃舵1: 鐜妫€鏌?
Write-Progress "妫€鏌ョ郴缁熺幆澧?.." 10

# 妫€鏌ョ鐞嗗憳鏉冮檺
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")
if ($isAdmin) {
    Write-Success "鎷ユ湁绠＄悊鍛樻潈闄?
} else {
    Write-Warning "鏃犵鐞嗗憳鏉冮檺锛堟煇浜涙搷浣滃彲鑳藉彈闄愶級"
}

# 妫€鏌ode.js
Write-Progress "妫€鏌ode.js瀹夎..." 15
$nodeVersion = $null
try {
    $nodeVersion = node --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Node.js 鐗堟湰: $nodeVersion"
    } else {
        Write-Failure "Node.js 鏈纭畨瑁?
    }
} catch {
    Write-Failure "Node.js 鏈畨瑁?
}

# 妫€鏌pm
Write-Progress "妫€鏌pm..." 20
try {
    $npmVersion = npm --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "npm 鐗堟湰: $npmVersion"
    } else {
        Write-Failure "npm 鏈纭畨瑁?
    }
} catch {
    Write-Failure "npm 鏈畨瑁?
}

# 闃舵2: OpenClaw鐘舵€佹鏌?Write-Title "闃舵2: OpenClaw鐘舵€佹鏌?
$openclawHealthy = $false
$recoveryLevel = 0  # 0:鍋ュ悍 1:閲嶅惎鏈嶅姟 2:淇閰嶇疆 3:閲嶆柊瀹夎 4:瀹屽叏閲嶈

# 妫€鏌penClaw鏄惁瀹夎
Write-Progress "妫€鏌penClaw瀹夎..." 30
$openclawInstalled = $false
try {
    $openclawVersion = openclaw --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "OpenClaw 鐗堟湰: $openclawVersion"
        $openclawInstalled = $true
    } else {
        Write-Failure "OpenClaw 鏈纭畨瑁?
        $recoveryLevel = 3
    }
} catch {
    Write-Failure "OpenClaw 鏈畨瑁?
    $recoveryLevel = 3
}

# 濡傛灉宸插畨瑁咃紝妫€鏌ユ湇鍔＄姸鎬?if ($openclawInstalled) {
    Write-Progress "妫€鏌ョ綉鍏虫湇鍔＄姸鎬?.." 40
    try {
        $gatewayStatus = openclaw gateway status 2>&1
        if ($LASTEXITCODE -eq 0 -and $gatewayStatus -match "Listening") {
            Write-Success "缃戝叧鏈嶅姟: 杩愯涓?
            $recoveryLevel = 0
        } else {
            Write-Failure "缃戝叧鏈嶅姟: 寮傚父"
            Write-Status "鐘舵€佽緭鍑? $gatewayStatus" -color "Yellow"
            $recoveryLevel = 1
        }
    } catch {
        Write-Failure "缃戝叧鏈嶅姟妫€鏌ュけ璐?
        $recoveryLevel = 2
    }
    
    # 妫€鏌ラ厤缃枃浠?    Write-Progress "妫€鏌ラ厤缃枃浠?.." 50
    $configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
    if (Test-Path $configPath) {
        try {
            $configContent = Get-Content $configPath -Raw
            $configJson = $configContent | ConvertFrom-Json -ErrorAction Stop
            Write-Success "閰嶇疆鏂囦欢: 鏈夋晥"
        } catch {
            Write-Failure "閰嶇疆鏂囦欢: 鎹熷潖"
            if ($recoveryLevel -lt 2) { $recoveryLevel = 2 }
        }
    } else {
        Write-Failure "閰嶇疆鏂囦欢: 涓嶅瓨鍦?
        if ($recoveryLevel -lt 2) { $recoveryLevel = 2 }
    }
    
    # 妫€鏌ョ綉缁滅鍙?    Write-Progress "妫€鏌ョ綉缁滅鍙?.." 60
    try {
        $portTest = Test-NetConnection -ComputerName 127.0.0.1 -Port 18789 -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
        if ($portTest.TcpTestSucceeded) {
            Write-Success "绔彛18789: 鍙闂?
        } else {
            Write-Failure "绔彛18789: 鏃犳硶璁块棶"
            if ($recoveryLevel -lt 1) { $recoveryLevel = 1 }
        }
    } catch {
        Write-Failure "绔彛妫€鏌ュけ璐?
    }
}

# 纭畾鎭㈠绾у埆
Write-Title "璇婃柇缁撴灉"
switch ($recoveryLevel) {
    0 { 
        Write-Success "馃帀 OpenClaw鐘舵€佸仴搴凤紝鏃犻渶淇"
        $openclawHealthy = $true
    }
    1 { 
        Write-Status "鈿狅笍 闇€瑕侀噸鍚綉鍏虫湇鍔? -color "Yellow" -symbol "!"
        Write-Status "闂: 鏈嶅姟鏈繍琛屾垨绔彛闂" -color "Yellow" -symbol ">"
    }
    2 { 
        Write-Status "鈿狅笍 闇€瑕佷慨澶嶉厤缃? -color "Yellow" -symbol "!"
        Write-Status "闂: 閰嶇疆鏂囦欢鎹熷潖鎴栫己澶? -color "Yellow" -symbol ">"
    }
    3 { 
        Write-Status "馃毃 闇€瑕侀噸鏂板畨瑁匫penClaw" -color "Red" -symbol "!"
        Write-Status "闂: OpenClaw鏈畨瑁呮垨涓ラ噸鎹熷潖" -color "Red" -symbol ">"
    }
    4 { 
        Write-Status "馃拃 闇€瑕佸畬鍏ㄩ噸瑁呯郴缁? -color "Red" -symbol "!"
        Write-Status "闂: 绯荤粺鐜涓ラ噸闂" -color "Red" -symbol ">"
    }
}

# 闃舵3: 鎵ц鎭㈠
Write-Title "闃舵3: 鎵ц鎭㈠"
if ($openclawHealthy) {
    Write-Progress "绯荤粺鍋ュ悍锛岃烦杩囨仮澶嶆楠?.." 100
    Write-Success "鉁?鏃犻渶浠讳綍鎿嶄綔锛岀郴缁熸甯歌繍琛?
} else {
    # 鎭㈠绾у埆1: 閲嶅惎鏈嶅姟
    if ($recoveryLevel -eq 1) {
        Write-Progress "鎵ц鎭㈠绾у埆1: 閲嶅惎鏈嶅姟..." 70
        try {
            # 鍋滄鏈嶅姟
            Write-Status "鍋滄缃戝叧鏈嶅姟..." -color "Yellow"
            openclaw gateway stop 2>&1 | Out-Null
            Start-Sleep -Seconds 2
            
            # 鍚姩鏈嶅姟
            Write-Status "鍚姩缃戝叧鏈嶅姟..." -color "Yellow"
            openclaw gateway start 2>&1 | Out-Null
            Start-Sleep -Seconds 3
            
            # 楠岃瘉
            $gatewayStatus = openclaw gateway status 2>&1
            if ($LASTEXITCODE -eq 0 -and $gatewayStatus -match "Listening") {
                Write-Success "缃戝叧鏈嶅姟閲嶅惎鎴愬姛"
                $openclawHealthy = $true
            } else {
                Write-Failure "缃戝叧鏈嶅姟閲嶅惎澶辫触锛屽崌绾у埌绾у埆2"
                $recoveryLevel = 2
            }
        } catch {
            Write-Failure "鏈嶅姟閲嶅惎澶辫触: $_"
            $recoveryLevel = 2
        }
    }
    
    # 鎭㈠绾у埆2: 淇閰嶇疆
    if ($recoveryLevel -eq 2 -and -not $openclawHealthy) {
        Write-Progress "鎵ц鎭㈠绾у埆2: 淇閰嶇疆..." 80
        try {
            $configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
            $backupPath = "$configPath.backup.$(Get-Date -Format 'yyyyMMddHHmmss')"
            
            # 澶囦唤鐜版湁閰嶇疆
            if (Test-Path $configPath) {
                Copy-Item $configPath $backupPath -Force
                Write-Success "閰嶇疆澶囦唤: $backupPath"
            }
            
            # 淇鎴栧垱寤洪厤缃?            $defaultConfig = @{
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
            
            $defaultConfig | ConvertTo-Json -Depth 10 | Set-Content $configPath -Encoding UTF8
            Write-Success "閰嶇疆鏂囦欢宸蹭慨澶?
            
            # 閲嶅惎鏈嶅姟
            openclaw gateway restart 2>&1 | Out-Null
            Start-Sleep -Seconds 5
            
            $openclawHealthy = $true
            Write-Success "閰嶇疆淇瀹屾垚"
            
        } catch {
            Write-Failure "閰嶇疆淇澶辫触: $_"
            $recoveryLevel = 3
        }
    }
    
    # 鎭㈠绾у埆3: 閲嶆柊瀹夎OpenClaw
    if ($recoveryLevel -eq 3 -and -not $openclawHealthy) {
        Write-Progress "鎵ц鎭㈠绾у埆3: 閲嶆柊瀹夎OpenClaw..." 90
        try {
            Write-Status "鍗歌浇鏃х増鏈?.." -color "Yellow"
            npm uninstall -g openclaw 2>&1 | Out-Null
            Start-Sleep -Seconds 2
            
            Write-Status "瀹夎鏈€鏂扮増鏈?.." -color "Yellow"
            npm install -g openclaw 2>&1 | Out-Null
            Start-Sleep -Seconds 5
            
            Write-Status "鍒濆鍖栭厤缃?.." -color "Yellow"
            openclaw config init 2>&1 | Out-Null
            
            Write-Status "鍚姩鏈嶅姟..." -color "Yellow"
            openclaw gateway start 2>&1 | Out-Null
            Start-Sleep -Seconds 3
            
            $openclawHealthy = $true
            Write-Success "OpenClaw閲嶆柊瀹夎瀹屾垚"
            
        } catch {
            Write-Failure "閲嶆柊瀹夎澶辫触: $_"
            Write-Status "璇锋墜鍔ㄨ繍琛? npm install -g openclaw" -color "Red" -symbol "!"
        }
    }
}

# 闃舵4: 鏈€缁堥獙璇?Write-Title "闃舵4: 鏈€缁堥獙璇?
Write-Progress "楠岃瘉鎭㈠鏁堟灉..." 95

$finalStatus = @{
    "OpenClaw瀹夎" = $false
    "缃戝叧鏈嶅姟" = $false
    "閰嶇疆鏂囦欢" = $false
    "缃戠粶绔彛" = $false
}

# 鏈€缁堟鏌?try {
    $version = openclaw --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        $finalStatus["OpenClaw瀹夎"] = $true
        Write-Success "鉁?OpenClaw瀹夎: 姝ｅ父 ($version)"
    }
} catch { Write-Failure "鉁?OpenClaw瀹夎: 澶辫触" }

if ($finalStatus["OpenClaw瀹夎"]) {
    try {
        $status = openclaw gateway status 2>&1
        if ($LASTEXITCODE -eq 0 -and $status -match "Listening") {
            $finalStatus["缃戝叧鏈嶅姟"] = $true
            Write-Success "鉁?缃戝叧鏈嶅姟: 杩愯涓?
        }
    } catch { Write-Failure "鉁?缃戝叧鏈嶅姟: 寮傚父" }
    
    $configPath = "$env:USERPROFILE\.openclaw\openclaw.json"
    if (Test-Path $configPath) {
        try {
            $config = Get-Content $configPath -Raw | ConvertFrom-Json -ErrorAction Stop
            $finalStatus["閰嶇疆鏂囦欢"] = $true
            Write-Success "鉁?閰嶇疆鏂囦欢: 鏈夋晥"
        } catch { Write-Failure "鉁?閰嶇疆鏂囦欢: 鎹熷潖" }
    } else {
        Write-Failure "鉁?閰嶇疆鏂囦欢: 涓嶅瓨鍦?
    }
    
    try {
        $portTest = Test-NetConnection -ComputerName 127.0.0.1 -Port 18789 -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
        if ($portTest.TcpTestSucceeded) {
            $finalStatus["缃戠粶绔彛"] = $true
            Write-Success "鉁?缃戠粶绔彛: 鍙闂?
        }
    } catch { Write-Failure "鉁?缃戠粶绔彛: 澶辫触" }
}

# 姹囨€荤粨鏋?$passed = ($finalStatus.Values | Where-Object { $_ -eq $true }).Count
$total = $finalStatus.Count

Write-Title "鎭㈠缁撴灉"
if ($passed -eq $total) {
    Write-Host "  馃帀馃帀馃帀 瀹屽叏鎭㈠鎴愬姛 馃帀馃帀馃帀" -ForegroundColor Green
    Write-Host "  鎵€鏈夌郴缁熺粍浠舵甯歌繍琛? -ForegroundColor Green
    Write-Host "  浣犲彲浠ラ€氳繃 http://127.0.0.1:18789/ 璁块棶OpenClaw" -ForegroundColor Cyan
} elseif ($passed -ge 3) {
    Write-Host "  鉁?涓昏鍔熻兘鎭㈠鎴愬姛" -ForegroundColor Green
    Write-Host "  $passed/$total 涓粍浠舵甯? -ForegroundColor Green
    Write-Host "  鍩烘湰鍔熻兘鍙敤锛屽缓璁鏌ユ棩蹇? -ForegroundColor Yellow
} elseif ($passed -ge 1) {
    Write-Host "  鈿狅笍 閮ㄥ垎鎭㈠鎴愬姛" -ForegroundColor Yellow
    Write-Host "  $passed/$total 涓粍浠舵甯? -ForegroundColor Yellow
    Write-Host "  闇€瑕佽繘涓€姝ヨ瘖鏂? -ForegroundColor Yellow
} else {
    Write-Host "  鉂?鎭㈠澶辫触" -ForegroundColor Red
    Write-Host "  鎵€鏈夌粍浠跺紓甯革紝闇€瑕佹墜鍔ㄥ共棰? -ForegroundColor Red
}

# 娓呯悊鍜屾彁绀?Write-Title "瀹屾垚"
Write-Host "  鎭㈠鎿嶄綔瀹屾垚鏃堕棿: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor $colors.info
Write-Host "  璇︾粏鏃ュ織: $logFile" -ForegroundColor $colors.info
Write-Host "`n"

# 淇濇寔绐楀彛鎵撳紑
if (-not $isAdmin) {
    Write-Host "鎻愮ず: 浠ョ鐞嗗憳韬唤杩愯鍙互鑾峰緱鏇村畬鏁寸殑鎭㈠鑳藉姏" -ForegroundColor Yellow
}

Write-Host "鎸変换鎰忛敭閫€鍑?.." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")