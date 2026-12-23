# install-client.ps1 -- Teyvat 7.3.0 client-side helper (run as Administrator on Win11 workstation)
# Actions:
#   -Action status    show client location, version, patch state, portproxy, dispatch probe
#   -Action install   backup original Astrolabe.dll -> Astrolabe_orig.dll, install Teyvat patch, set portproxy
#   -Action restore   put original Astrolabe.dll back
# Options:
#   -ClientRoot "D:\...\Genshin Impact Game"   explicit client root (auto-detected if omitted)
#   -PortProxy lan|public|clear|keep           default: lan on install, keep on status/restore
param(
  [ValidateSet("status","install","restore")][string]$Action = "status",
  [ValidateSet("lan","public","clear","keep")][string]$PortProxy = "keep",
  [string]$ClientRoot = ""
)
$ErrorActionPreference = "Stop"
$PatchSrc   = Join-Path $PSScriptRoot "Astrolabe.dll"
$LanAddr    = "192.168.1.10";  $LanPort  = 8088
$PubAddr    = "203.0.113.10"; $PubPort  = 28088
$ListenAddr = "127.0.0.1";     $ListenPort = 8088
$script:foundRoot = $null

function Test-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Find-Client {
  $cands = @()
  if ($ClientRoot) { $cands += $ClientRoot }
  $cands += @(
    "D:\HoYoPlay\games\Genshin Impact Game",
    "C:\Program Files\HoYoPlay\games\Genshin Impact Game",
    "D:\Program Files\HoYoPlay\games\Genshin Impact Game",
    "E:\HoYoPlay\games\Genshin Impact Game",
    "D:\Genshin Impact Game", "E:\Genshin Impact Game", "C:\Genshin Impact Game",
    "D:\Games\Genshin Impact Game", "E:\Games\Genshin Impact Game"
  )
  foreach ($c in $cands) {
    if (Test-Path -LiteralPath (Join-Path $c "GenshinImpact.exe")) { return $c }
  }
  # fallback: shallow scan for GenshinImpact.exe (skip the CN client: YuanShen.exe)
  foreach ($drv in @("C:\","D:\","E:\")) {
    if (-not (Test-Path $drv)) { continue }
    $hit = Get-ChildItem -LiteralPath $drv -Filter "GenshinImpact.exe" -Recurse -Depth 4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { return $hit.DirectoryName }
  }
  return $null
}

function Get-ClientVersion([string]$root) {
  $cfg = Join-Path $root "config.ini"
  if (-not (Test-Path -LiteralPath $cfg)) { return "(no config.ini)" }
  $line = Get-Content -LiteralPath $cfg -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\s*game_version\s*=' } | Select-Object -First 1
  if ($line) { return ($line -replace '^\s*game_version\s*=\s*','').Trim() }
  return "(unknown)"
}

function Get-Hash([string]$p) {
  if (-not (Test-Path -LiteralPath $p)) { return $null }
  (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
}

function Show-Status {
  Write-Host "== client =="
  $root = Find-Client
  $script:foundRoot = $root
  if (-not $root) { Write-Host "  NOT FOUND (OS client with GenshinImpact.exe). CN client YuanShen.exe is NOT what Teyvat expects." }
  else {
    Write-Host ("  root    : {0}" -f $root)
    Write-Host ("  version : {0}" -f (Get-ClientVersion $root))
    $plugins = Join-Path $root "GenshinImpact_Data\Plugins"
    $dll = Join-Path $plugins "Astrolabe.dll"
    $orig = Join-Path $plugins "Astrolabe_orig.dll"
    $hyp  = Join-Path $plugins "HYPass.dll"
    Write-Host ("  plugins : {0}" -f $plugins)
    Write-Host ("  HYPass.dll present: {0}" -f (Test-Path -LiteralPath $hyp))
    Write-Host ("  Astrolabe.dll exists: {0}" -f (Test-Path -LiteralPath $dll))
    Write-Host ("  Astrolabe_orig.dll (backup) exists: {0}" -f (Test-Path -LiteralPath $orig))
    if (Test-Path -LiteralPath $dll) {
      $h = Get-Hash $dll
      $ph = if (Test-Path -LiteralPath $PatchSrc) { Get-Hash $PatchSrc } else { $null }
      Write-Host ("  Astrolabe.dll sha256: {0}" -f $h)
      if ($ph) { Write-Host ("  is Teyvat patch: {0}" -f ($h -eq $ph)) }
    }
  }
  Write-Host "== portproxy (127.0.0.1:8088) =="
  $pp = netsh interface portproxy show v4tov4
  $hit = $pp | Select-String -Pattern ([regex]::Escape($ListenAddr) + "\s+" + $ListenPort)
  if ($hit) { $hit | ForEach-Object { Write-Host ("  " + $_.Line.Trim()) } } else { Write-Host "  (none)" }
  Write-Host "== dispatch probe via portproxy =="
  try {
    $r = Invoke-WebRequest -UseBasicParsing -Uri ("http://{0}:{1}/" -f $ListenAddr, $ListenPort) -TimeoutSec 5
    Write-Host ("  http://{0}:{1}/ -> {2}" -f $ListenAddr, $ListenPort, $r.StatusCode)
  } catch { Write-Host ("  http://{0}:{1}/ -> FAILED: {2}" -f $ListenAddr, $ListenPort, $_.Exception.Message) }
  Write-Host "== direct to LAN server =="
  try {
    $r2 = Invoke-WebRequest -UseBasicParsing -Uri ("http://{0}:{1}/" -f $LanAddr, $LanPort) -TimeoutSec 5
    Write-Host ("  http://{0}:{1}/ -> {2}" -f $LanAddr, $LanPort, $r2.StatusCode)
  } catch { Write-Host ("  http://{0}:{1}/ -> FAILED: {2}" -f $LanAddr, $LanPort, $_.Exception.Message) }
  Write-Host ("== admin: {0}" -f (Test-Admin))
}

function Set-PortProxy([string]$mode) {
  if (-not (Test-Admin)) { throw "portproxy requires Administrator PowerShell" }
  if ($mode -eq "clear") {
    netsh interface portproxy delete v4tov4 listenaddress=$ListenAddr listenport=$ListenPort 2>$null | Out-Null
    Write-Host "portproxy cleared."
    return
  }
  if ($mode -eq "lan")    { $t = $LanAddr; $tp = $LanPort }
  elseif ($mode -eq "public") { $t = $PubAddr; $tp = $PubPort }
  else { return }
  netsh interface portproxy delete v4tov4 listenaddress=$ListenAddr listenport=$ListenPort 2>$null | Out-Null
  netsh interface portproxy add v4tov4 listenaddress=$ListenAddr listenport=$ListenPort connectaddress=$t connectport=$tp | Out-Null
  Write-Host ("portproxy: {0}:{1} -> {2}:{3}" -f $ListenAddr, $ListenPort, $t, $tp)
}

function Do-Install {
  if (-not (Test-Admin)) { throw "install needs Administrator (write to game dir + netsh)" }
  $root = $script:foundRoot
  if (-not $root) { $root = Find-Client }
  if (-not $root) { throw "GenshinImpact.exe not found. Pass -ClientRoot." }
  if (-not (Test-Path -LiteralPath $PatchSrc)) { throw "patch dll not found next to this script: $PatchSrc" }
  $ver = Get-ClientVersion $root
  if ($ver -ne "7.3.0") { Write-Warning ("client version is '{0}', Teyvat expects 7.3.0. Continuing anyway." -f $ver) }
  $plugins = Join-Path $root "GenshinImpact_Data\Plugins"
  if (-not (Test-Path -LiteralPath $plugins)) { throw "missing $plugins" }
  $dll  = Join-Path $plugins "Astrolabe.dll"
  $orig = Join-Path $plugins "Astrolabe_orig.dll"
  $hyp  = Join-Path $plugins "HYPass.dll"
  if (-not (Test-Path -LiteralPath $hyp)) { Write-Warning "HYPass.dll not found in $plugins (README says it must stay next to the patch)." }
  if ((Test-Path -LiteralPath $dll) -and (-not (Test-Path -LiteralPath $orig))) {
    Copy-Item -LiteralPath $dll -Destination $orig -Force
    Write-Host ("backup  : {0} -> Astrolabe_orig.dll" -f $dll)
  } elseif (Test-Path -LiteralPath $orig) {
    Write-Host "backup already exists (Astrolabe_orig.dll), keeping it."
  } else {
    Write-Warning "original Astrolabe.dll not present; nothing to back up. Restore will remove the patch dll."
  }
  Copy-Item -LiteralPath $PatchSrc -Destination $dll -Force
  Write-Host ("patched : {0} (sha256 {1})" -f $dll, (Get-Hash $dll))
  $ppMode = if ($PortProxy -eq "keep") { "lan" } else { $PortProxy }
  Set-PortProxy $ppMode
}

function Do-Restore {
  if (-not (Test-Admin)) { throw "restore needs Administrator" }
  $root = $script:foundRoot
  if (-not $root) { $root = Find-Client }
  if (-not $root) { throw "GenshinImpact.exe not found. Pass -ClientRoot." }
  $plugins = Join-Path $root "GenshinImpact_Data\Plugins"
  $dll  = Join-Path $plugins "Astrolabe.dll"
  $orig = Join-Path $plugins "Astrolabe_orig.dll"
  if (Test-Path -LiteralPath $orig) {
    Copy-Item -LiteralPath $orig -Destination $dll -Force
    Write-Host ("restored: Astrolabe_orig.dll -> Astrolabe.dll")
  } else {
    Write-Warning "no Astrolabe_orig.dll backup found; leaving files as-is."
  }
  if ($PortProxy -ne "keep") { Set-PortProxy $PortProxy }
}

switch ($Action) {
  "status"  { Show-Status }
  "install" { Do-Install; Write-Host ""; Show-Status }
  "restore" { Do-Restore; Write-Host ""; Show-Status }
}
