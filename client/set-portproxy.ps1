# set-portproxy.ps1 -- run as Administrator on the Win11 workstation
# The patched Astrolabe.dll talks to http://127.0.0.1:8088, so map it to the real server with netsh portproxy.
# Usage:
#   .\set-portproxy.ps1 -Mode lan      # 127.0.0.1:8088 -> 192.168.1.10:8088   (LAN direct)
#   .\set-portproxy.ps1 -Mode public   # 127.0.0.1:8088 -> 203.0.113.10:28088 (public VPS)
#   .\set-portproxy.ps1 -Mode clear    # remove the portproxy rule
param([Parameter(Mandatory=$true)][ValidateSet("lan","public","clear")][string]$Mode)

$listen = "127.0.0.1"; $lport = 8088
if ($Mode -eq "clear") {
    netsh interface portproxy delete v4tov4 listenaddress=$listen listenport=$lport 2>$null | Out-Null
    Write-Host "portproxy cleared."
} else {
    if ($Mode -eq "lan") { $target = "192.168.1.10"; $tport = 8088 }
    else                 { $target = "203.0.113.10"; $tport = 28088 }
    netsh interface portproxy delete v4tov4 listenaddress=$listen listenport=$lport 2>$null | Out-Null
    netsh interface portproxy add v4tov4 listenaddress=$listen listenport=$lport connectaddress=$target connectport=$tport | Out-Null
    Write-Host ("portproxy: {0}:{1} -> {2}:{3}" -f $listen, $lport, $target, $tport)
    try {
        $r = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:8088/" -TimeoutSec 5
        Write-Host ("probe http://127.0.0.1:8088/ -> {0}" -f $r.StatusCode)
    } catch {
        Write-Host ("probe http://127.0.0.1:8088/ -> FAILED: {0}" -f $_.Exception.Message)
    }
}
netsh interface portproxy show v4tov4
