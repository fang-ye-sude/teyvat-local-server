# Teyvat Local Server (原神 7.3.0 本地研究服务端)

自用的原神 7.3.0 局域网研究环境：服务端 + 客户端补丁 + 抽卡/商城辅助脚本，用于协议、任务、抽卡与地图系统的学习研究。

## 目录

| 路径 | 说明 |
| --- | --- |
| `server/grasscutter.jar` | 服务端主程序（Java 21，含本地改动：抽卡分池、成就领奖、观景点交互、去水印、低延迟 KCP 等）——见 Releases 附件 |
| `server/config.example.json` | 脱敏配置示例（控制台密码 / 密钥 / 服务器地址为占位符，部署前自行修改） |
| `server/data/gacha/records.html`、`details.html` | 祈愿历史记录 / 概率详情页模板（放进服务端工作目录 `data/gacha/`） |
| `server/source-overrides/` | 相对上游改过的 13 个 Java 源文件（按包路径放置，供复核） |
| `client/Astrolabe.dll` | 客户端补丁（WinHTTP 本地重定向、本机登录公钥、原生 `UID:` 显示，已清理第三方品牌字符串） |
| `client/install-client.ps1`、`set-portproxy.ps1` | 客户端安装 / 端口转发脚本（Windows PowerShell 管理员） |

## 服务端部署

1. 环境：Linux x86_64、Java 21、MongoDB 8（本地 `127.0.0.1:27017`）。
2. 目录：新建 `/opt/teyvat/`，放入 `grasscutter.jar`、`config.json`（由 `config.example.json` 改地址与密码后复制）、`data/gacha/*.html`；资源包（ExcelBinOutput / Scripts / BinOutput 等导出数据）按开源社区流程另行准备，放到同目录 `resources/`。
3. 启动：`java -Xms1G -Xmx3G -XX:+UseG1GC -XX:MaxGCPauseMillis=50 -jar grasscutter.jar`（首次启动生成 `resources` 缓存与日志）。
4. 端口：`8088/tcp`（dispatch HTTP，登录 / 控制台 / 祈愿历史页）与 `22101/udp`（KCP 游戏服）。
5. 常用调整（`config.json` → `server.game`）：`tickRateMs=50`、`kcpInterval=10`、`loadEntitiesForPlayerRange=120`；`server.http.webConsole.password` 务必改成自己的强口令。
6. 祈愿历史：登录后游戏内「历史记录」走 `http://<服务端>:8088/gacha?...`，页面模板在 `data/gacha/`；抽卡记录存 MongoDB `gachas` 集合。

## 客户端部署（Windows 工作站）

```powershell
# 管理员 PowerShell，放到 C:\teyvat-client\ 后：
.\install-client.ps1 -Action status
.\install-client.ps1 -Action install -PortProxy lan
```

- 先关游戏 / 启动器；脚本会把原 `Astrolabe.dll` 备份为 `Astrolabe_orig.dll`。
- 服务端地址在 `install-client.ps1` 顶部 `$LanAddr` / `$PubAddr` 修改。
- 登录用任意账号密码（服务端 `account.autoCreate=true` 自动建号），首次进入 9 位 UID。

## 本版改动摘要

- 抽卡（唯一卡池 6666）：5★ 角色 10% / 5★ 武器 10% / 4★ 角色 30% / 4★ 武器 5% / 3★ 45%；十连保底 5★、40 抽起软保底、60 抽必出；关闭捕获明光动画与概率。
- 成就：修复 7.x 客户端把单个成就领奖发到目标奖励请求（`id_list` 为成就 id）导致“点了没反应”。
- 观景点（ViewPoint gadget）：补 `GadgetInteractRsp(INTERACT_VIEW)`，可正常交互。
- 右下角 UID：不再下发改写水印的登录 Lua 壳，显示客户端原生 `UID: <数字>`。
- 祈愿历史：补齐历史 / 详情页模板，`/gacha` 正常出记录。
- 延迟：`tickRateMs 50`、`kcpInterval 10`、`loadEntitiesForPlayerRange 120`、KCP ACK 即时发送、G1 低停顿 JVM 参数；block 脚本改在场景初始化线程预加载（去掉首次进图在 tick 线程卡顿的 50s）、分组查找走 group→block 索引、探索/调查刷怪半径与频率下调、去掉菜单暂停导致的 WARN 噪音。
- 品牌清理：全部界面 / 配置 / 资源 / 补丁字符串去第三方标识。

## 许可与致谢

- 服务端基于 [Grasscutter](https://github.com/Grasscutters/Grasscutter)（AGPL-3.0）的 7.3.0 协议分支继续修改，按 AGPL-3.0 发布，见 `LICENSE`、`NOTICE`。
- 客户端补丁 DLL 基于社区开源补丁思路（WinHTTP 重定向 + 登录公钥适配），仅用于本地学习研究，请勿用于商业用途或联机作弊。
