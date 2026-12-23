# Teyvat 客户端侧文件（工作站 Windows）

| 文件 | 说明 |
| --- | --- |
| `Astrolabe.dll` | 客户端补丁 DLL（881152 字节）：把游戏内 WinHTTP 外网请求导向本地 8088；使用本机登录公钥；保留客户端原生 `UID:` 右下角显示（已去掉第三方水印与品牌字样） |
| `install-client.ps1` | 自动找 `GenshinImpact.exe`（OS 客户端）→ 备份原 `Astrolabe.dll` 为 `Astrolabe_orig.dll` → 覆盖补丁 → 设 portproxy |
| `set-portproxy.ps1` | 单独改 `127.0.0.1:8088` 转发目标：`-Mode lan\|public\|clear` |

放到工作站 `C:\teyvat-client\`（管理员 PowerShell）：

```powershell
cd C:\teyvat-client
.\install-client.ps1 -Action status                    # 看客户端版本、补丁状态、探测
.\install-client.ps1 -Action install -PortProxy lan    # 备份+打补丁+设内网端口转发
.\install-client.ps1 -Action restore -PortProxy clear  # 还原原始 Astrolabe.dll 并清掉转发
```

要点：
- 必须**先关掉游戏/启动器**再换 dll。
- 只认 `GenshinImpact.exe`（OS 客户端）；国服 `YuanShen.exe` 不适用。
- `GenshinImpact_Data\Plugins\HYPass.dll` 必须与原版同版本留在同目录（脚本会检查并告警）。
- 服务端地址在安装脚本参数里（`$LanAddr`/`$PubAddr`），按自己的部署改。
- 登录：随意用户名/密码（服务端 `account.autoCreate=true` 可自动建号）。
