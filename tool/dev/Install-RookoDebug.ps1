<#
.SYNOPSIS
  Builds and installs the Rooko debug APK without force-stopping the app, so Android keeps
  Rooko's Accessibility service enabled.

.DESCRIPTION
  `flutter run` force-stops the app before installing (flutter_tools AndroidDevice.startApp
  calls `am force-stop`). Android removes a force-stopped package's Accessibility service from
  the enabled list, so every `flutter run` turns Rooko's tracking off. This script instead:

    1. builds with the Gradle-managed Temurin 17 JDK (Flutter's own Gradle run picks Android
       Studio's newer JDK, which fails at :app:kspDebugKotlin),
    2. updates in place with `adb install -r` (no force-stop, data kept),
    3. launches MainActivity without `-S`,
    4. optionally attaches Flutter for hot reload (`-Attach`).

  If Accessibility is still lost (for example after a manual force-stop), `-RestoreAccessibility`
  re-adds only Rooko's service to `enabled_accessibility_services` over adb, keeping any other
  enabled services. This changes a secure setting on the device, so it runs only when you pass
  the switch.

.EXAMPLE
  .\tool\dev\Install-RookoDebug.ps1 -Attach
.EXAMPLE
  .\tool\dev\Install-RookoDebug.ps1 -SkipBuild -RestoreAccessibility
#>
[CmdletBinding()]
param(
    [string]$Serial = '',
    [switch]$SkipBuild,
    [switch]$Attach,
    [switch]$RestoreAccessibility
)

# Windows PowerShell 5.1 turns native stderr (Gradle warnings) into terminating errors under
# 'Stop'; failures are detected through exit codes and explicit throws instead.
$ErrorActionPreference = 'Continue'
$Package = 'com.heykakaa.rooko'
$Service = "$Package/$Package.SelectedAppAccessibilityService"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$Apk = Join-Path $RepoRoot 'build\app\outputs\flutter-apk\app-debug.apk'

function Invoke-Adb {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    $all = @()
    if ($Serial) { $all += @('-s', $Serial) }
    $all += $Arguments
    $output = & adb @all
    if ($LASTEXITCODE -ne 0) { throw "adb $($Arguments -join ' ') failed ($LASTEXITCODE)" }
    return $output
}

function Get-EnabledServices {
    $value = (Invoke-Adb shell settings get secure enabled_accessibility_services | Out-String).Trim()
    if ($value -eq 'null') { return '' }
    return $value
}

function Test-RookoServiceEnabled {
    return ((Get-EnabledServices).Split(':') -contains $Service)
}

$devices = & adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
if (-not $devices) { throw 'No authorized adb device is connected.' }
if (-not $Serial -and @($devices).Count -gt 1) { throw 'More than one device is connected; pass -Serial.' }

if (-not $SkipBuild) {
    $jdk = Get-ChildItem "$env:USERPROFILE\.gradle\jdks" -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '17' -and (Test-Path (Join-Path $_.FullName 'bin\java.exe')) } |
        Select-Object -First 1
    if ($jdk) { $env:JAVA_HOME = $jdk.FullName } else { Write-Warning 'No Gradle-managed JDK 17 found; using the current JAVA_HOME.' }
    $sqliteTmp = Join-Path $RepoRoot 'tmp\sqlite'
    New-Item -ItemType Directory -Force $sqliteTmp | Out-Null
    Push-Location (Join-Path $RepoRoot 'android')
    try {
        & .\gradlew.bat :app:assembleDebug --no-configuration-cache --console=plain --quiet "-Dorg.sqlite.tmpdir=$sqliteTmp"
        if ($LASTEXITCODE -ne 0) { throw 'Gradle assembleDebug failed.' }
    } finally { Pop-Location }
}
if (-not (Test-Path $Apk)) { throw "APK not found: $Apk" }

$wasEnabled = Test-RookoServiceEnabled
Write-Host "Rooko Accessibility before install: $(if ($wasEnabled) { 'on' } else { 'off' })"
Write-Host 'Installing in place (confirm on the phone if it asks)...'
Invoke-Adb install -r $Apk | Out-Null
Invoke-Adb shell am start -n "$Package/.MainActivity" | Out-Null

Start-Sleep -Seconds 2
$isEnabled = Test-RookoServiceEnabled
if (-not $isEnabled -and $RestoreAccessibility) {
    $current = Get-EnabledServices
    $updated = if ($current) { "$current`:$Service" } else { $Service }
    Invoke-Adb shell settings put secure enabled_accessibility_services $updated | Out-Null
    Invoke-Adb shell settings put secure accessibility_enabled 1 | Out-Null
    Start-Sleep -Seconds 1
    $isEnabled = Test-RookoServiceEnabled
    Write-Host "Restored Rooko Accessibility over adb: $(if ($isEnabled) { 'on' } else { 'still off' })"
} elseif (-not $isEnabled) {
    Write-Warning 'Rooko Accessibility is off. Turn it on in Android Settings > Accessibility, or rerun with -RestoreAccessibility.'
} else {
    Write-Host 'Rooko Accessibility after install: on'
}

if ($Attach) {
    Push-Location $RepoRoot
    try {
        $attachArgs = @('attach')
        if ($Serial) { $attachArgs += @('-d', $Serial) }
        & flutter @attachArgs
    } finally { Pop-Location }
}
