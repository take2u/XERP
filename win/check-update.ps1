# XERP auto-update check (called by T-ERP.bat before backend start)
# Exits silently on network error / timeout / parse failure.
$ErrorActionPreference = 'SilentlyContinue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$versionFile = Join-Path $root 'version.txt'
$localVer = '0.0.0'
if (Test-Path $versionFile) { $localVer = ((Get-Content $versionFile -Raw).Trim()) }

# 1) Fetch latest release: Gitee first (fast in China), fallback to GitHub (public, no auth)
$rel = $null
try {
  $rels = Invoke-RestMethod -Uri 'https://gitee.com/api/v5/repos/heartz88/XERP/releases' -TimeoutSec 8
  $rels = @($rels) | Where-Object { $_.assets | Where-Object { $_.name -eq 'winUpdateGit.zip' } }
  $rel = $rels | Sort-Object @{Expression={[version]($_.tag_name -replace '^v','')}} -Descending | Select-Object -First 1
} catch {
  try {
    $rels2 = Invoke-RestMethod -Uri 'https://api.github.com/repos/take2u/XERP/releases?per_page=50' -Headers @{ 'User-Agent' = 'XERP-Updater' } -TimeoutSec 8
    $rels2 = @($rels2) | Where-Object { $_.assets | Where-Object { $_.name -eq 'winUpdateGit.zip' } }
    $rel = $rels2 | Sort-Object @{Expression={[version]($_.tag_name -replace '^v','')}} -Descending | Select-Object -First 1
  } catch { exit 0 }
}
if (-not $rel) { exit 0 }

$remoteVer = [string]$rel.tag_name
if ($remoteVer -like 'v*') { $remoteVer = $remoteVer.Substring(1) }

# 2) Version compare (year.month.day[.seq])
try {
  $lv = [version]$localVer
  $rv = [version]$remoteVer
  if ($rv -le $lv) { exit 0 }
} catch { exit 0 }

# 3) Locate update asset
$asset = $rel.assets | Where-Object { $_.name -eq 'winUpdateGit.zip' } | Select-Object -First 1
if (-not $asset) { exit 0 }

# 4) Download
$tmpZip = Join-Path $env:TEMP ('xerp-update-' + [guid]::NewGuid().ToString('N') + '.zip')
$tmpDir = Join-Path $env:TEMP ('xerp-update-' + [guid]::NewGuid().ToString('N'))
try {
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmpZip -TimeoutSec 120
} catch { exit 0 }

# 5) Extract and apply (backend not started yet; keep web\uploads and data)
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
