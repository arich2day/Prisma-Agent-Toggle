<#
.SYNOPSIS
    Toggles Prisma Access Agent (pacli) between Enabled and Disabled on Windows without admin privileges.
.EXAMPLE
    .\toggle-pacli.ps1
    .\toggle-pacli.ps1 -Status
    .\toggle-pacli.ps1 -Notify
#>
[CmdletBinding()]
param(
    [switch]$Notify,
    [switch]$Status,
    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Help) {
    Write-Output 'Usage: toggle-pacli.ps1 [-Notify] [-Status] [-Help]'
    Write-Output 'Toggles Prisma Access Agent (pacli) between Enabled and Disabled without admin privileges.'
    exit 0
}

function Find-Pacli {
    $cmd = Get-Command 'pacli.exe' -ErrorAction SilentlyContinue
    if ($null -ne $cmd -and (Test-Path -LiteralPath $cmd.Source)) {
        return $cmd.Source
    }

    $candidates = @()
    if (-not [string]::IsNullOrWhiteSpace($env:ProgramFiles)) {
        $candidates += (Join-Path $env:ProgramFiles 'Palo Alto Networks\Prisma Access Agent\pacli.exe')
    }
    if (-not [string]::IsNullOrWhiteSpace(${env:ProgramFiles(x86)})) {
        $candidates += (Join-Path ${env:ProgramFiles(x86)} 'Palo Alto Networks\Prisma Access Agent\pacli.exe')
    }
    if (-not [string]::IsNullOrWhiteSpace($env:LocalAppData)) {
        $candidates += (Join-Path $env:LocalAppData 'Programs\Palo Alto Networks\Prisma Access Agent\pacli.exe')
    }

    foreach ($path in $candidates) {
        if (Test-Path -LiteralPath $path) {
            return $path
        }
    }

    return $null
}

function Invoke-Pacli {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    # Temporarily relax ErrorActionPreference so native stderr lines do not throw
    # NativeCommandError in Windows PowerShell 5.1 before we inspect $LASTEXITCODE.
    $prevPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $rawOutput = & $FilePath @Arguments 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $prevPreference
    }

    $text = ($rawOutput | ForEach-Object { $_.ToString() }) -join "`n"
    return [PSCustomObject]@{
        ExitCode = $exitCode
        Output   = $text
    }
}

function Show-Notification {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Message
    )

    if (-not $Notify) {
        return
    }

    # Primary: native Windows 10/11 WinRT Toast notification (no third-party modules required)
    try {
        [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]

        $safeTitle = [System.Security.SecurityElement]::Escape($Title)
        $safeMessage = [System.Security.SecurityElement]::Escape($Message)

        $toastXml = @"
<toast>
  <visual>
    <binding template="ToastText02">
      <text id="1">$safeTitle</text>
      <text id="2">$safeMessage</text>
    </binding>
  </visual>
</toast>
"@
        $xmlDoc = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xmlDoc.LoadXml($toastXml)
        $toast = New-Object Windows.UI.Notifications.ToastNotification $xmlDoc
        $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show($toast)
        return
    }
    catch {
        # Fallback below if WinRT toast is unavailable
    }

    # Fallback: Windows Forms system tray balloon notification
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop

        $trayIcon = New-Object System.Windows.Forms.NotifyIcon
        $trayIcon.Icon = [System.Drawing.SystemIcons]::Information
        $trayIcon.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
        $trayIcon.BalloonTipTitle = $Title
        $trayIcon.BalloonTipText = $Message
        $trayIcon.Visible = $true
        $trayIcon.ShowBalloonTip(3000)
        Start-Sleep -Milliseconds 3200
        $trayIcon.Visible = $false
        $trayIcon.Dispose()
    }
    catch {
        # Suppress notification errors so toggle result still succeeds cleanly
    }
}

function Show-ErrorAndExit {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [int]$ExitCode = 1
    )

    [Console]::Error.WriteLine("Error: $Message")
    if ($Notify) {
        try {
            Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
            [void][System.Windows.Forms.MessageBox]::Show(
                $Message,
                'Prisma Access Toggle Error',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            )
        }
        catch {
            # Ignore UI errors in headless sessions
        }
    }
    exit $ExitCode
}

function Get-PacliState {
    param(
        [Parameter(Mandatory = $true)][string]$StatusText
    )

    $trimmed = $StatusText.Trim()

    # Try JSON parsing first
    try {
        $jsonStart = $trimmed.IndexOf('{')
        if ($jsonStart -ge 0) {
            $parsed = ($trimmed.Substring($jsonStart)) | ConvertFrom-Json
            if ($null -ne $parsed) {
                $stateProp = $parsed.PSObject.Properties['state']
                if ($null -ne $stateProp -and -not [string]::IsNullOrWhiteSpace([string]$stateProp.Value)) {
                    return [string]$stateProp.Value
                }
            }
        }
    }
    catch {
        # Fall through to regex fallback
    }

    if ($trimmed -match '"state"\s*:\s*"([^"]+)"') {
        return $Matches[1]
    }

    if ($trimmed -match '(?m)^State:\s*(\S+)') {
        return $Matches[1]
    }

    return ''
}

$pacli = Find-Pacli
if ([string]::IsNullOrWhiteSpace($pacli)) {
    Show-ErrorAndExit 'Could not find pacli.exe. Ensure Prisma Access Agent is installed.'
}

$statusResult = Invoke-Pacli -FilePath $pacli -Arguments @('status', '--json')
if ($statusResult.ExitCode -ne 0) {
    Show-ErrorAndExit "Failed to query pacli status: $($statusResult.Output.Trim())"
}

$currentState = Get-PacliState -StatusText $statusResult.Output

if ($Status) {
    $displayState = if ([string]::IsNullOrWhiteSpace($currentState)) { 'Unknown' } else { $currentState }
    Write-Output "Prisma Access Agent state: $displayState"
    exit 0
}

switch ($currentState.ToLowerInvariant()) {
    'enabled' {
        $toggleResult = Invoke-Pacli -FilePath $pacli -Arguments @('disable')
        if ($toggleResult.ExitCode -ne 0) {
            Show-ErrorAndExit "Failed to disable Prisma Access Agent: $($toggleResult.Output.Trim())"
        }
        $newState = 'Disabled'
    }
    'disabled' {
        $toggleResult = Invoke-Pacli -FilePath $pacli -Arguments @('enable')
        if ($toggleResult.ExitCode -ne 0) {
            Show-ErrorAndExit "Failed to enable Prisma Access Agent: $($toggleResult.Output.Trim())"
        }
        $newState = 'Enabled'
    }
    default {
        $displayState = if ([string]::IsNullOrWhiteSpace($currentState)) { 'Unknown' } else { $currentState }
        Show-ErrorAndExit "Unexpected Prisma Access Agent state: '$displayState'"
    }
}

Write-Output "Prisma Access Agent is now $newState."
Show-Notification -Title 'Prisma Access Agent' -Message "Agent is now $newState"
