# open-dsh.ps1 — DeepSeek Harness 桌面启动器（终端窗口版）
# 双击运行：终止 3080 端口残留实例 → 在本终端窗口前台启动 dsh web →
# 服务就绪后用 Microsoft Edge 打开控制台。关闭本终端窗口（或 Ctrl+C）即终止进程。
# 配置：复制 config.example.ps1 为 config.ps1 并按需修改；未配置时自动探测。
$ErrorActionPreference = 'Continue'

# ---- 配置加载 ----
$ConfigFile = Join-Path $PSScriptRoot 'config.ps1'
if (Test-Path $ConfigFile) { . $ConfigFile }

if (-not $WebUrl)   { $WebUrl   = 'http://127.0.0.1:3080' }
if (-not $NodePath) { $NodePath = (Get-Command node -ErrorAction SilentlyContinue).Source }
if (-not $DshCli)   { $DshCli   = (Get-Command dsh -ErrorAction SilentlyContinue).Source }
if (-not $WorkDir)  { $WorkDir  = $PSScriptRoot }
if (-not $EdgePath) { $EdgePath = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe' }
if (-not $DshHome)  { $DshHome  = Join-Path $HOME '.dsh' }
if (-not $LogFile)  { $LogFile  = Join-Path $WorkDir 'open-dsh.log' }

if (-not $NodePath -or -not (Test-Path $NodePath)) {
  Write-Host "[错误] 找不到 node.exe。请复制 config.example.ps1 为 config.ps1 并设置 `$NodePath。" -ForegroundColor Red
  Read-Host '按回车键退出'
  exit 1
}
if (-not $DshCli -or -not (Test-Path $DshCli)) {
  Write-Host "[错误] 找不到 dsh CLI。请复制 config.example.ps1 为 config.ps1 并设置 `$DshCli（建议填 bin.js 绝对路径）。" -ForegroundColor Red
  Read-Host '按回车键退出'
  exit 1
}

try { $Host.UI.RawUI.WindowTitle = 'DeepSeek Harness — 关闭本窗口即停止服务' } catch {}

function Write-LauncherLog($m) {
  "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m | Add-Content -Path $LogFile -Encoding UTF8
}

function Get-DshPids {
  $pids = @()
  foreach ($line in (netstat -ano | Select-String ':3080\s' | Select-String 'LISTENING')) {
    $parts = ($line.ToString() -split '\s+')
    $pidVal = $parts[$parts.Length - 1]
    if ($pidVal -match '^\d+$') { $pids += [int]$pidVal }
  }
  return @($pids | Sort-Object -Unique)
}

Write-Host '=============================================='
Write-Host ' DeepSeek Harness 控制台'
Write-Host ' 保持本窗口打开即可使用；'
Write-Host ' 关闭本窗口（或按 Ctrl+C）即停止服务。'
Write-Host '=============================================='
Write-Host ''

# 单实例保护：已有控制终端时，本次双击直接退出
$mutex = New-Object System.Threading.Mutex($false, 'Local\DSH_Launcher')
$acquired = $false
try { $acquired = $mutex.WaitOne(0) } catch { $acquired = $true }  # 上一个实例异常退出则视为已获得
if (-not $acquired) {
  Write-Host '已有一个 DeepSeek Harness 控制窗口在运行。' -ForegroundColor Yellow
  Read-Host '按回车键退出'
  exit 0
}

# 1) 终止 3080 上的残留监听，保证本窗口的进程是唯一实例
$stale = @(Get-DshPids)
foreach ($id in $stale) {
  try {
    Stop-Process -Id $id -Force -ErrorAction Stop
    Write-LauncherLog ("killed stale pid " + $id)
    Write-Host ("已停止旧实例 PID " + $id) -ForegroundColor Yellow
  } catch {
    try { & taskkill /F /PID $id 2>$null | Out-Null; Write-LauncherLog ("taskkill stale pid " + $id) } catch {}
  }
}
$deadline = (Get-Date).AddSeconds(15)
while (@(Get-DshPids).Count -gt 0 -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 300 }

# 2) 启动 dsh web（与当前终端共用控制台，关窗即随窗口终止）
Write-Host 'DeepSeek Harness 正在启动，请稍候……'
$env:DSH_HOME = $DshHome
if ($ExtraPath) { $env:Path = "$ExtraPath;$env:Path" }
Remove-Item Env:DSH_SESSION_ID, Env:DSH_SESSION_JSONL, Env:DSH_WEB_URL, Env:DSH_SHELL -ErrorAction SilentlyContinue

if ($DshCli -like '*.js') {
  $p = Start-Process -FilePath $NodePath -ArgumentList @($DshCli, 'web') -WorkingDirectory $WorkDir -NoNewWindow -PassThru
} else {
  $p = Start-Process -FilePath $DshCli -ArgumentList @('web') -WorkingDirectory $WorkDir -NoNewWindow -PassThru
}
Write-LauncherLog ("started dsh web pid " + $p.Id)

# 3) 等待服务就绪后用 Microsoft Edge 打开控制台
$up = $false
$deadline = (Get-Date).AddSeconds(60)
while ((Get-Date) -lt $deadline) {
  if (@(Get-DshPids).Count -gt 0) { $up = $true; break }
  if ($p.HasExited) { break }
  Start-Sleep -Milliseconds 500
}

if ($up) {
  if ($EdgePath -and (Test-Path $EdgePath)) {
    Start-Process -FilePath $EdgePath -ArgumentList $WebUrl
  } else {
    Start-Process $WebUrl
  }
  Write-LauncherLog 'server up, browser opened'
} else {
  Write-Host 'DeepSeek Harness 启动失败或超时，请查看上方日志。' -ForegroundColor Red
}

# 4) 前台等待：本窗口保持打开，关闭窗口 / Ctrl+C 即终止服务
Wait-Process -Id $p.Id
Write-LauncherLog 'server stopped'
Write-Host ''
Write-Host 'DeepSeek Harness 已停止。' -ForegroundColor Green
Start-Sleep -Seconds 2

$mutex.ReleaseMutex() | Out-Null
$mutex.Dispose()
