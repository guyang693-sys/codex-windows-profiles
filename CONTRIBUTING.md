# Contributing

Thanks for helping improve Codex Windows Profiles.

## Before opening a pull request

1. Keep the launcher dependency-free and Windows PowerShell 5.1 compatible.
2. Do not add code that reads, uploads, prints, or copies `auth.json`.
3. Preserve clear errors and avoid changing the default `%USERPROFILE%\.codex`
   profile.
4. Run the local smoke test on Windows:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Launcher.ps1
   ```

5. Update both `README.md` and `README.zh-CN.md` when behavior changes.

## Reporting compatibility issues

Include the Windows version, `OpenAI.Codex` package version, and the exact error
message. Remove user names, paths, account identifiers, and all credential data
from logs or screenshots before posting.
