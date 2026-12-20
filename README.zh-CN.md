# Codex Windows Profiles

在 Windows 上用一个命令启动多个相互隔离的 Codex Desktop 配置。

[English](README.md)

这是一个独立的社区启动器，与 OpenAI 没有隶属关系，也未获得 OpenAI 官方背书。

## 这个项目解决什么问题

Codex Desktop 默认把登录状态、设置、会话和 Electron 数据放在同一套目录里。
本工具通过给每个配置指定独立的 Codex 主目录和 Electron 用户目录，启动电脑上
已经安装的官方客户端。这样可以让不同配置登录不同账号，同时保留原来的默认配置。

启动器**不会读取、复制、导出或修改 `auth.json`**。

## 使用要求

- Windows 10 或 Windows 11
- 已从 Microsoft Store 安装包名为 `OpenAI.Codex` 的 Codex Desktop
- Windows PowerShell 5.1 或 PowerShell 7
- 不需要管理员权限

已在 Windows 11 和 `OpenAI.Codex` 版本 `26.1209.5187.0` 上验证。

## 快速开始

克隆仓库，或者下载 ZIP 并解压：

```powershell
git clone https://github.com/guyang693-sys/codex-windows-profiles.git
cd codex-windows-profiles
```

启动一个命名配置，例如 `work`：

```powershell
.\src\Start-CodexProfile.cmd work
```

第一次启动会打开一个全新的登录窗口。用该配置对应的账号登录后，两套 Codex
可以同时运行。以后再次启动同一个名字，就会回到同一套配置。

如果 Windows 正在使用尚未启动完成的本地代理（例如刚开机时），启动器会先等待
本地代理端口就绪，最多等待 45 秒。可以用 `-ProxyWaitSeconds` 调整时间，或用
`-ProxyWaitSeconds 0` 关闭等待。

也可以直接调用 PowerShell 脚本：

```powershell
.\src\Start-CodexProfile.ps1 -Name work
```

只检查将使用的安装包和目录，不实际启动：

```powershell
.\src\Start-CodexProfile.ps1 -Name work -CheckOnly
```

## 配置名称与数据位置

名称可以包含英文字母、数字、下划线和连字符，并且必须以字母或数字开头。
例如：`work`、`personal`、`AccountB`、`team-2`。

每套配置保存在：

```text
%LOCALAPPDATA%\CodexAccounts\<配置名称>\
  codex-home\   登录、配置、会话、日志和 SQLite 状态
  app-data\     Electron 与内置浏览器用户数据
```

原来的默认配置 `%USERPROFILE%\.codex` 不会被修改。

如需把配置保存到其他根目录：

```powershell
.\src\Start-CodexProfile.ps1 -Name work -Root D:\CodexProfiles
```

## 隔离原理

启动器只为新启动的进程设置以下变量，并让官方客户端使用独立的用户数据目录：

| 设置 | 作用 |
| --- | --- |
| `CODEX_HOME` | 隔离配置、登录凭据、会话、日志和其他 Codex 状态 |
| `CODEX_SQLITE_HOME` | 防止外部继承的 SQLite 路径导致不同配置共用数据库 |
| `CODEX_ELECTRON_USER_DATA_PATH` | 为 Windows Electron 客户端指定独立用户数据目录和单实例锁 |
| `--user-data-dir` | 让内置 Chromium 用户目录指向同一隔离目录 |

`CODEX_HOME` 和 `CODEX_SQLITE_HOME` 是 Codex 官方文档列出的设置。
`CODEX_ELECTRON_USER_DATA_PATH` 是在已安装桌面客户端代码中验证的内部开关，
不属于公开配置承诺；未来客户端更新后可能发生变化。

## 常见问题

### 浏览器已经验证完成，但 Codex 窗口没有继续跳转

浏览器登录完成后会回跳 `http://localhost:1455/auth/callback`。这个请求必须直接
到达本机的 Codex 进程。如果代理或系统 VPN 把本机回环流量送到远端节点，远端节点
会尝试连接它自己的 `127.0.0.1:1455`，登录就会卡住。

- 确保 `localhost`、`127.0.0.1`、`::1` 等回环地址绕过代理；开启代理软件的
  “私有网络直连”也有帮助。
- Windows 版 Karing 可在 **设置 → 系统代理 → 允许绕过系统代理的域名** 中删除
  `<-loopback>`。在 Chromium 内核浏览器中，该指令会取消默认的回环直连规则，
  使登录回调被送进代理而不是本机 Codex 监听端口。
- 代理日志中，回调应由本机或直连处理，不应出现远端节点访问
  `127.0.0.1:1455`。
- 修改代理设置后，重新启动对应的 Codex 配置再试登录。

## 使用建议

- 一次只为一个配置完成浏览器登录。
- 如果浏览器自动使用了错误账号，请换一个浏览器资料或无痕窗口，并明确选择目标账号。
- 不要在配置之间复制 `auth.json`。OAuth 刷新令牌可能轮换，复制可能导致原登录失效。
- 每个配置目录都可能包含缓存凭据和聊天历史，应当像密码一样妥善保管。
- 遵守各账号适用的服务条款。本项目不绕过额度、不共享订阅权益，也不合并账号额度。

## 删除某个配置

1. 关闭该配置对应的 Codex 窗口。
2. 删除 `%LOCALAPPDATA%\CodexAccounts\<配置名称>`。

默认 Codex 配置不会受到影响。

## 开发与测试

在已安装 Codex Desktop 的 Windows 电脑上运行本地烟雾测试：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Launcher.ps1
```

参与贡献前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)，安全问题请按
[SECURITY.md](SECURITY.md) 处理。

## 许可证

[MIT](LICENSE)
