[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\src\Start-CodexProfile.ps1'
$scriptPath = (Resolve-Path -LiteralPath $scriptPath).Path

function Assert-True {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
}

$tokens = $null
$parseErrors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref]$tokens,
    [ref]$parseErrors
)
Assert-True ($parseErrors.Count -eq 0) 'PowerShell script has no syntax errors'

foreach ($name in @('work', 'personal', 'AccountB', 'team-2')) {
    $plan = & $scriptPath -Name $name -CheckOnly
    Assert-True ($plan.Name -eq $name) "Plan keeps profile name $name"
    Assert-True ($plan.CodexHome.EndsWith("\$name\codex-home")) "Codex home is isolated for $name"
    Assert-True ($plan.AppData.EndsWith("\$name\app-data")) "App data is isolated for $name"
    Assert-True (Test-Path -LiteralPath $plan.Executable) "Codex executable exists for $name"
}

foreach ($badName in @('..\escape', 'bad/name', 'bad name', '-dash', ('a' * 33))) {
    $failed = $false
    try {
        & $scriptPath -Name $badName -CheckOnly -ErrorAction Stop | Out-Null
    }
    catch {
        $failed = $true
    }
    Assert-True $failed "Rejects invalid profile name: $badName"
}

Write-Host 'All launcher smoke tests passed.' -ForegroundColor Green
