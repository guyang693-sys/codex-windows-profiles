[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$')]
    [string]$Name,

    [ValidateNotNullOrEmpty()]
    [string]$Root = (Join-Path $env:LOCALAPPDATA 'CodexAccounts'),

    [ValidateRange(0, 300)]
    [int]$ProxyWaitSeconds = 45,

    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

function Resolve-CodexPackage {
    $package = Get-AppxPackage -Name 'OpenAI.Codex' |
        Where-Object { $_.InstallLocation } |
        Sort-Object { [version]$_.Version } -Descending |
        Select-Object -First 1

    if (-not $package) {
        throw 'The OpenAI.Codex Windows package is not installed for this user.'
    }

    $exe = Join-Path $package.InstallLocation 'app\ChatGPT.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        throw "Codex executable not found: $exe"
    }

    return [pscustomobject]@{
        Package = $package
        Executable = $exe
    }
}

function Get-LocalProxyEndpoints {
    try {
        $settings = Get-ItemProperty `
            -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' `
            -ErrorAction Stop
        if ($settings.ProxyEnable -ne 1 -or [string]::IsNullOrWhiteSpace($settings.ProxyServer)) {
            return @()
        }

        $endpoints = @()
        foreach ($match in [regex]::Matches(
            [string]$settings.ProxyServer,
            '(?i)(?:^|=|//)(?:127\.0\.0\.1|localhost|\[::1\]):(\d{1,5})'
        )) {
            $port = 0
            if ([int]::TryParse($match.Groups[1].Value, [ref]$port) -and
                $port -ge 1 -and $port -le 65535) {
                $endpoints += $port
            }
        }
        return @($endpoints | Select-Object -Unique)
    }
    catch {
        return @()
    }
}

function Test-LocalProxyPort {
    param([int]$Port)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $result = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        if ($result.AsyncWaitHandle.WaitOne(300)) {
            $client.EndConnect($result)
            return $true
        }
        return $false
    }
    catch {
        return $false
    }
    finally {
        $client.Close()
    }
}

function Wait-ForLocalProxy {
    param(
        [int[]]$Ports,
        [int]$TimeoutSeconds
    )

    if ($Ports.Count -eq 0 -or $TimeoutSeconds -le 0) {
        return
    }

    foreach ($port in $Ports) {
        if (Test-LocalProxyPort -Port $port) {
            return
        }
    }

    Write-Host "Waiting up to $TimeoutSeconds seconds for the local system proxy..."
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        foreach ($port in $Ports) {
            if (Test-LocalProxyPort -Port $port) {
                return
            }
        }
    }

    Write-Warning 'The local system proxy is not accepting connections; launching Codex anyway.'
}

try {
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        throw 'This launcher supports Windows only.'
    }

    $rootPath = [IO.Path]::GetFullPath($Root)
    $profileRoot = [IO.Path]::GetFullPath((Join-Path $rootPath $Name))
    $expectedPrefix = $rootPath.TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar
    ) + [IO.Path]::DirectorySeparatorChar

    if (-not $profileRoot.StartsWith(
        $expectedPrefix,
        [StringComparison]::OrdinalIgnoreCase
    )) {
        throw 'The resolved profile path is outside the selected root directory.'
    }

    $codexHome = Join-Path $profileRoot 'codex-home'
    $appData = Join-Path $profileRoot 'app-data'
    $resolved = Resolve-CodexPackage
    $localProxyPorts = @(Get-LocalProxyEndpoints)

    if ($CheckOnly) {
        [pscustomobject]@{
            Name = $Name
            Package = $resolved.Package.PackageFullName
            Executable = $resolved.Executable
            CodexHome = $codexHome
            SqliteHome = $codexHome
            AppData = $appData
            LocalProxyPorts = $localProxyPorts
            LocalProxyReady = @($localProxyPorts | Where-Object { Test-LocalProxyPort -Port $_ }).Count -gt 0
        }
        return
    }

    Wait-ForLocalProxy -Ports $localProxyPorts -TimeoutSeconds $ProxyWaitSeconds
    New-Item -ItemType Directory -Path $codexHome, $appData -Force | Out-Null

    $previous = @{
        CODEX_HOME = $env:CODEX_HOME
        CODEX_SQLITE_HOME = $env:CODEX_SQLITE_HOME
        CODEX_ELECTRON_USER_DATA_PATH = $env:CODEX_ELECTRON_USER_DATA_PATH
    }

    try {
        # The Electron override is honored only when an explicit user-data path is set.
        $env:CODEX_HOME = $codexHome
        $env:CODEX_SQLITE_HOME = $codexHome
        $env:CODEX_ELECTRON_USER_DATA_PATH = $appData

        Start-Process -FilePath $resolved.Executable `
            -ArgumentList "--user-data-dir=`"$appData`"" | Out-Null
    }
    finally {
        foreach ($key in $previous.Keys) {
            if ($null -eq $previous[$key]) {
                Remove-Item -Path "Env:$key" -ErrorAction SilentlyContinue
            }
            else {
                Set-Item -Path "Env:$key" -Value $previous[$key]
            }
        }
    }
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
