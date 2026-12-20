# Codex Windows Profiles

Launch multiple isolated Codex Desktop profiles on Windows with one command.

[简体中文](README.zh-CN.md)

This is an independent community launcher. It is not affiliated with or
endorsed by OpenAI.

## Why this exists

Codex Desktop normally keeps its login, settings, sessions, and Electron
profile in one shared location. This launcher starts the official installed app
with a separate Codex home and Electron user-data directory for each profile.
Each profile can sign in with a different account while the original profile
keeps running.

The launcher does not read, copy, export, or modify `auth.json`.

## Requirements

- Windows 10 or Windows 11
- Codex Desktop installed from the Microsoft Store as package `OpenAI.Codex`
- Windows PowerShell 5.1 or PowerShell 7
- No administrator rights

Validated with `OpenAI.Codex` version `26.1209.5187.0`.

## Quick start

Clone the repository, or download and extract the ZIP:

```powershell
git clone https://github.com/guyang693-sys/codex-windows-profiles.git
cd codex-windows-profiles
```

Start a named profile:

```powershell
.\src\Start-CodexProfile.cmd work
```

The first launch opens a fresh sign-in window. Sign in with the account for
that profile, then keep both Codex windows open. Launch the same name again to
reopen the same profile.

If Windows is configured to use a local proxy that is still starting, for
example immediately after a reboot, the launcher waits up to 45 seconds for its
port before starting Codex. Adjust this with `-ProxyWaitSeconds` or disable it
with `-ProxyWaitSeconds 0`.

You can also call PowerShell directly:

```powershell
.\src\Start-CodexProfile.ps1 -Name work
```

Check the resolved package and directories without launching:

```powershell
.\src\Start-CodexProfile.ps1 -Name work -CheckOnly
```

## Profiles

Names may contain letters, numbers, underscores, and hyphens, and must start
with a letter or number. Examples: `work`, `personal`, `AccountB`, `team-2`.

Each profile is stored under:

```text
%LOCALAPPDATA%\CodexAccounts\<profile-name>\
  codex-home\   login, config, sessions, logs, and SQLite state
  app-data\     Electron and browser profile state
```

The original default profile at `%USERPROFILE%\.codex` is not changed.

To use a different root directory:

```powershell
.\src\Start-CodexProfile.ps1 -Name work -Root D:\CodexProfiles
```

## How isolation works

The launcher sets these per-process environment variables and starts the
official packaged executable with a matching `--user-data-dir` argument:

| Setting | Purpose |
| --- | --- |
| `CODEX_HOME` | Separates config, credentials, sessions, logs, and other Codex state |
| `CODEX_SQLITE_HOME` | Prevents inherited SQLite overrides from sharing state between profiles |
| `CODEX_ELECTRON_USER_DATA_PATH` | Gives the Windows Electron app a separate user-data root and single-instance lock |
| `--user-data-dir` | Points Chromium's embedded profile at the same isolated directory |

`CODEX_HOME` and `CODEX_SQLITE_HOME` are documented Codex settings.
`CODEX_ELECTRON_USER_DATA_PATH` was verified inside the packaged Desktop app and
is not a public configuration guarantee. A future app update may change it.

## Troubleshooting

### Browser verification finishes, but the Codex window does not advance

The browser login flow returns to `http://localhost:1455/auth/callback`. That
callback must reach the Codex process on your computer directly. If a proxy or
system VPN sends loopback traffic to a remote node, the remote node tries to
connect to its own `127.0.0.1:1455` and the login stalls.

- Make sure loopback hosts such as `localhost`, `127.0.0.1`, and `::1` bypass
  the proxy. Private or local network direct routing is also useful.
- With Karing on Windows, open **Settings -> System Proxy -> domains that bypass
  the system proxy** and remove `<-loopback>`. In Chromium-based browsers that
  token cancels the implicit loopback bypass, allowing the callback to be sent
  to the proxy instead of the local Codex listener.
- In the proxy log, the callback should be handled locally or directly, not by
  a remote node dialing `127.0.0.1:1455`.
- Restart the affected Codex profile after changing proxy settings and retry
  the sign-in flow.

## Good practices

- Complete browser sign-in for one profile at a time.
- If a browser automatically reuses the wrong account, use another browser
  profile or a private window and explicitly pick the intended account.
- Do not copy `auth.json` between profiles. OAuth refresh tokens can rotate and
  invalidate the copied session.
- Treat every profile directory as sensitive. It can contain cached credentials
  and conversation history.
- Follow the terms that apply to each account. This project does not bypass
  quotas, share entitlements, or pool accounts.

## Remove a profile

1. Close the Codex window for that profile.
2. Delete `%LOCALAPPDATA%\CodexAccounts\<profile-name>`.

The default Codex profile is not touched.

## Development

Run the local smoke tests on a Windows machine with Codex Desktop installed:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Launcher.ps1
```

See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
