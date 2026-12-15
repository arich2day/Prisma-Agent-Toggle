<#
.SYNOPSIS
    Installs (or uninstalls) the Prisma Access Agent toggle script and Desktop shortcut on Windows.
    Works both from a local clone and as a standalone PowerShell one-liner (irm ... | iex).
    No administrator privileges required.
#>
[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Help) {
    Write-Output 'Usage: install.ps1 [-Uninstall] [-Help]'
    Write-Output 'Installs toggle-pacli.ps1 to %USERPROFILE%\scripts and creates a Desktop shortcut (no admin privileges required).'
    return
}

$installDir = Join-Path $env:USERPROFILE 'scripts'
$installScript = Join-Path $installDir 'toggle-pacli.ps1'
$desktopDir = [Environment]::GetFolderPath('Desktop')
$shortcutPath = Join-Path $desktopDir 'Toggle Prisma Access.lnk'
$rawToggleUrl = 'https://raw.githubusercontent.com/arich2day/Prisma-Agent-Toggle/main/toggle-pacli.ps1'

if ($Uninstall) {
    if (Test-Path -LiteralPath $installScript) {
        Remove-Item -LiteralPath $installScript -Force
    }
    if (Test-Path -LiteralPath $shortcutPath) {
        Remove-Item -LiteralPath $shortcutPath -Force
    }
    Write-Output 'Uninstalled:'
    Write-Output "  Script:           $installScript"
    Write-Output "  Desktop Shortcut: $shortcutPath"
    return
}

function Find-PrismaIcon {
    $searchDirs = @()
    if (-not [string]::IsNullOrWhiteSpace($env:ProgramFiles)) {
        $searchDirs += (Join-Path $env:ProgramFiles 'Palo Alto Networks\Prisma Access Agent')
    }
    if (-not [string]::IsNullOrWhiteSpace(${env:ProgramFiles(x86)})) {
        $searchDirs += (Join-Path ${env:ProgramFiles(x86)} 'Palo Alto Networks\Prisma Access Agent')
    }
    if (-not [string]::IsNullOrWhiteSpace($env:LocalAppData)) {
        $searchDirs += (Join-Path $env:LocalAppData 'Programs\Palo Alto Networks\Prisma Access Agent')
    }

    foreach ($dir in $searchDirs) {
        if (-not (Test-Path -LiteralPath $dir)) {
            continue
        }

        # Prefer dedicated .ico file if shipped
        $ico = Get-ChildItem -LiteralPath $dir -Filter '*.ico' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -ne $ico) {
            return "$($ico.FullName),0"
        }

        # Next prefer GUI executable icon, then pacli.exe
        foreach ($exeName in @('PrismaAccessAgent.exe', 'Prisma Access Agent.exe', 'PanGPA.exe', 'pacli.exe')) {
            $exePath = Join-Path $dir $exeName
            if (Test-Path -LiteralPath $exePath) {
                return "$exePath,0"
            }
        }
    }

    # Built-in Windows network/shield icon fallback
    return "$env:SystemRoot\System32\imageres.dll,101"
}

# 1. Install toggle-pacli.ps1 (copy local file if present, otherwise download from GitHub)
New-Item -ItemType Directory -Path $installDir -Force | Out-Null

$scriptRoot = Get-Variable -Name 'PSScriptRoot' -ValueOnly -ErrorAction SilentlyContinue
$localScript = $null
if (-not [string]::IsNullOrWhiteSpace($scriptRoot)) {
    $candidate = Join-Path $scriptRoot 'toggle-pacli.ps1'
    if (Test-Path -LiteralPath $candidate) {
        $localScript = $candidate
    }
}

if ($null -ne $localScript) {
    Copy-Item -LiteralPath $localScript -Destination $installScript -Force
}
else {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    catch {
        # Ignore on newer .NET runtimes where TLS 1.2+ is already enforced
    }
    Write-Output 'Downloading toggle-pacli.ps1 from GitHub...'
    Invoke-WebRequest -Uri $rawToggleUrl -OutFile $installScript -UseBasicParsing
}

# Remove Mark-of-the-Web if downloaded so Windows never prompts before running
Unblock-File -LiteralPath $installScript -ErrorAction SilentlyContinue

# 2. Create Desktop shortcut (.lnk) — runs minimized/hidden with ExecutionPolicy Bypass, no admin needed
$wshShell = New-Object -ComObject WScript.Shell
$shortcut = $wshShell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$installScript`" -Notify"
$shortcut.WorkingDirectory = $installDir
$shortcut.WindowStyle = 7  # Minimized (prevents console window flash without needing VBScript)
$shortcut.Description = 'Toggle Prisma Access Agent (Enabled / Disabled) without admin privileges'
$shortcut.IconLocation = Find-PrismaIcon
$shortcut.Save()

Write-Output 'Installed:'
Write-Output "  Script:           $installScript"
Write-Output "  Desktop Shortcut: $shortcutPath"
Write-Output ''
Write-Output 'Double-click "Toggle Prisma Access" on your Desktop to toggle Prisma Access Agent.'
