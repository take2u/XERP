# XERP 自动更新检查（由 T-ERP.bat 在启动主程序前调用）
# 说明：断网/超时/解析失败均静默退出，不影响系统启动。
$ErrorActionPreference = 'SilentlyContinue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$versionFile = Join-Path $root 'version.txt'
$localVer = '0.0.0'
if (Test-Path $versionFile) { $localVer = ((Get-Content $versionFile -Raw).Trim()) }

# 1) 读取最新 Release：优先 GitHub，失败自动回退 Gitee（公开仓库，无需登录）
$rel = $null
try {
  $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/take2u/XERP/releases/latest' -Headers @{ 'User-Agent' = 'XERP-Updater' } -TimeoutSec 8
} catch {
  try {
    $rels = Invoke-RestMethod -Uri 'https://gitee.com/api/v5/repos/heartz88/XERP/releases' -TimeoutSec 8
    $rel = $rels | Select-Object -First 1
  } catch { exit 0 }
}
if (-not $rel) { exit 0 }

$remoteVer = [string]$rel.tag_name
if ($remoteVer -like 'v*') { $remoteVer = $remoteVer.Substring(1) }

# 2) 版本比较（格式：年.月.日[.序号]）
try {
  $lv = [version]$localVer
  $rv = [version]$remoteVer
  if ($rv -le $lv) { exit 0 }
} catch { exit 0 }

# 3) 定位更新包资产
$asset = $rel.assets | Where-Object { $_.name -eq 'winUpdateGithub.zip' } | Select-Object -First 1
if (-not $asset) { exit 0 }

# 4) 下载
$tmpZip = Join-Path $env:TEMP ('xerp-update-' + [guid]::NewGuid().ToString('N') + '.zip')
$tmpDir = Join-Path $env:TEMP ('xerp-update-' + [guid]::NewGuid().ToString('N'))
try {
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmpZip -TimeoutSec 120
} catch { exit 0 }

# 5) 解压并应用（后端尚未启动，可安全覆盖；保留 web\uploads 和 data）
try {
  Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force
  $src = Join-Path $tmpDir 'winUpdate'
  if (-not (Test-Path $src)) { $src = $tmpDir }

  $newExe = Join-Path $src 'tse-erp.exe'
  if (Test-Path $newExe) { Copy-Item $newExe (Join-Path $root 'tse-erp.exe') -Force }

  $srcWeb = Join-Path $src 'web'
  $dstWeb = Join-Path $root 'web'
  if ((Test-Path $srcWeb) -and (Test-Path $dstWeb)) {
    Copy-Item (Join-Path $srcWeb '*') $dstWeb -Recurse -Force
  }

  foreach ($f in @('T.ico','Stop.bat','config.yaml')) {
    $sf = Join-Path $src $f
    if (Test-Path $sf) { Copy-Item $sf (Join-Path $root $f) -Force }
  }

  $remoteVer | Out-File $versionFile -Encoding ascii -Force
} catch {
} finally {
  Remove-Item $tmpZip -Force -ErrorAction SilentlyContinue
  Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
