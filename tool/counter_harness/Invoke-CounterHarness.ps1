<#
.SYNOPSIS
  Debug-only, content-free accuracy harness for Rooko's estimated Reels/Shorts counter.

.DESCRIPTION
  Drives a connected device with adb swipes (ordinary adb input, not Accessibility actions)
  while the debug build records aggregate estimator categories. It reports:
    - forward swipes vs. counted outcomes (recall / overcount),
    - counted outcomes during a stationary hold (should be 0),
    - counted outcomes after back-swipes to already-seen items (should be 0 within 5 min),
    - label-shape rows that show which static resource IDs change once per item.

  The app writes only allowlisted app/version names, static resource names, and category
  totals. No labels, hashes, item identifiers, or timestamps leave the device. The optional
  -Record screen recording contains feed media; it is saved under the git-ignored tmp/ folder
  for manual ground-truth review only and should be deleted after review.

  Prerequisites: debug build installed, tracking consent given, Accessibility on, the target
  app selected in Rooko. Open the Reels or Shorts feed yourself when prompted.

.EXAMPLE
  .\tool\counter_harness\Invoke-CounterHarness.ps1 -App instagram -Swipes 20
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('instagram', 'youtube')][string]$App,
    [ValidateRange(1, 200)][int]$Swipes = 20,
    [ValidateRange(500, 20000)][int]$DwellMs = 2500,
    [ValidateRange(0, 60000)][int]$StationaryMs = 8000,
    [ValidateRange(0, 20)][int]$BackSwipes = 3,
    [string]$Serial = '',
    [switch]$Record,
    # Skip the Enter prompt when the feed is already open (for non-interactive shells).
    [switch]$NoPrompt,
    # Also record label-shape rows. Adds a bounded root walk per scan, which slows the worker,
    # so use it to discover anchors and leave it off when measuring accuracy.
    [switch]$LabelShapes
)

$ErrorActionPreference = 'Stop'
$Package = 'com.heykakaa.rooko'
$SummaryFile = 'files/detector_estimator_summary.tsv'
$LabelFile = 'files/detector_label_shape_summary.tsv'
$AllMarkers = @('files/detector_estimator_summary_enabled', 'files/detector_label_shape_enabled')
$Markers = if ($LabelShapes) { $AllMarkers } else { @($AllMarkers[0]) }
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$OutDir = Join-Path $RepoRoot ("tmp\counter-harness\" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$App")
New-Item -ItemType Directory -Force $OutDir | Out-Null

function Invoke-Adb {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    $all = @()
    if ($Serial) { $all += @('-s', $Serial) }
    $all += $Arguments
    $output = & adb @all
    if ($LASTEXITCODE -ne 0) { throw "adb $($Arguments -join ' ') failed ($LASTEXITCODE)" }
    return $output
}

function Set-Markers {
    foreach ($marker in $Markers) { Invoke-Adb shell run-as $Package touch $marker | Out-Null }
}

function Get-Summary {
    $text = & adb @(if ($Serial) { @('-s', $Serial) }) exec-out run-as $Package cat $SummaryFile 2>$null
    $result = @{}
    foreach ($line in @($text)) {
        $parts = "$line".Split("`t")
        if ($parts.Count -eq 4 -and $parts[0] -eq $App) {
            $result[$parts[2]] = [int]$parts[3]
        }
    }
    return $result
}

function Get-Category($summary, [string]$name) {
    if ($summary.ContainsKey($name)) { return $summary[$name] } else { return 0 }
}

function Wait-Flush { Start-Sleep -Milliseconds 3500 }

function Invoke-Swipe([bool]$Forward) {
    $x = [int]($script:Width / 2)
    $low = [int]($script:Height * 0.75)
    $high = [int]($script:Height * 0.25)
    if ($Forward) { Invoke-Adb shell input swipe $x $low $x $high 220 | Out-Null }
    else { Invoke-Adb shell input swipe $x $high $x $low 220 | Out-Null }
}

# --- Preflight ---------------------------------------------------------------------------
$devices = & adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
if (-not $devices) { throw 'No authorized adb device is connected.' }
try { Invoke-Adb shell run-as $Package ls files | Out-Null }
catch { throw "run-as failed: install the debug build of $Package first." }

$size = (Invoke-Adb shell wm size | Select-Object -Last 1) -replace '.*:\s*', ''
$script:Width, $script:Height = $size.Trim().Split('x') | ForEach-Object { [int]$_ }

Invoke-Adb shell run-as $Package rm -f $SummaryFile $LabelFile | Out-Null
foreach ($marker in $AllMarkers) { Invoke-Adb shell run-as $Package rm -f $marker | Out-Null }
Set-Markers

$feedName = if ($App -eq 'instagram') { 'Instagram Reels' } else { 'YouTube Shorts' }
if (-not $NoPrompt) {
    Write-Host "Open the $feedName feed on the phone, let the first item settle, then press Enter."
    [void](Read-Host)
}
Set-Markers
Wait-Flush
$baseline = Get-Summary
# A settled item can emit no events; wait, then use one warm-up swipe before the baseline.
for ($attempt = 0; $attempt -lt 4 -and (Get-Category $baseline 'FEED_RECOGNIZED') -eq 0; $attempt++) {
    if ($attempt -eq 3) { Invoke-Swipe $true }
    Wait-Flush
    $baseline = Get-Summary
}
if ((Get-Category $baseline 'FEED_RECOGNIZED') -eq 0) {
    throw "Rooko has not recognized the $feedName feed. Check consent, Accessibility, app selection, and that the feed is open."
}

$recordJob = $null
if ($Record) {
    $recordSeconds = [Math]::Min(180, [int](($Swipes + $BackSwipes) * $DwellMs / 1000 + $StationaryMs / 1000 + 20))
    $adbArgs = @(); if ($Serial) { $adbArgs += @('-s', $Serial) }
    $recordJob = Start-Job -ScriptBlock {
        param($a, $t) & adb @a shell screenrecord --time-limit $t /sdcard/rooko-harness.mp4
    } -ArgumentList (, $adbArgs), $recordSeconds
    Start-Sleep -Seconds 1
}

# --- Forward swipes ----------------------------------------------------------------------
Write-Host "Running $Swipes forward swipes ($DwellMs ms dwell)..."
for ($i = 1; $i -le $Swipes; $i++) {
    Invoke-Swipe $true
    Start-Sleep -Milliseconds $DwellMs
    if ($i % 10 -eq 0) { Set-Markers }
}
Wait-Flush
$afterForward = Get-Summary

# --- Stationary hold ---------------------------------------------------------------------
if ($StationaryMs -gt 0) {
    Write-Host "Holding still for $StationaryMs ms..."
    Start-Sleep -Milliseconds $StationaryMs
    Wait-Flush
}
$afterHold = Get-Summary

# --- Back swipes (revisits) ----------------------------------------------------------------
if ($BackSwipes -gt 0) {
    Write-Host "Running $BackSwipes back swipes to already-seen items..."
    for ($i = 1; $i -le $BackSwipes; $i++) {
        Invoke-Swipe $false
        Start-Sleep -Milliseconds $DwellMs
    }
    Wait-Flush
}
$afterBack = Get-Summary

if ($recordJob) {
    Wait-Job $recordJob -Timeout 200 | Out-Null
    Remove-Job $recordJob -Force
    Invoke-Adb pull /sdcard/rooko-harness.mp4 (Join-Path $OutDir 'screen.mp4') | Out-Null
    Invoke-Adb shell rm -f /sdcard/rooko-harness.mp4 | Out-Null
}

# --- Pull label-shape aggregate, then clean up the device -----------------------------------
$labelText = & adb @(if ($Serial) { @('-s', $Serial) }) exec-out run-as $Package cat $LabelFile 2>$null
@($labelText) | Set-Content -Encoding utf8 (Join-Path $OutDir 'label-shapes.tsv')
foreach ($marker in $AllMarkers) { Invoke-Adb shell run-as $Package rm -f $marker | Out-Null }
Invoke-Adb shell run-as $Package rm -f $SummaryFile $LabelFile | Out-Null

# --- Report --------------------------------------------------------------------------------
function Get-Delta($from, $to, $name) { (Get-Category $to $name) - (Get-Category $from $name) }

$forwardCounted = Get-Delta $baseline $afterForward 'OUTCOME_COUNTED'
$holdCounted = Get-Delta $afterForward $afterHold 'OUTCOME_COUNTED'
$backCounted = Get-Delta $afterHold $afterBack 'OUTCOME_COUNTED'
$recall = [Math]::Round([Math]::Min($forwardCounted, $Swipes) / $Swipes * 100, 1)
$over = [Math]::Max(0, $forwardCounted - $Swipes)

$report = New-Object System.Collections.Generic.List[string]
$version = (Invoke-Adb shell dumpsys package ($(if ($App -eq 'instagram') { 'com.instagram.android' } else { 'com.google.android.youtube' })) |
    Select-String 'versionName=' | Select-Object -First 1).ToString().Trim()
$report.Add("Rooko counter harness - $feedName - $version")
$report.Add("Forward swipes: $Swipes   counted: $forwardCounted   recall: $recall%   overcount: $over")
$report.Add("Stationary hold counted: $holdCounted (expected 0)")
$report.Add("Back-swipe revisits ($BackSwipes) counted: $backCounted (expected 0 within the 5-minute dedupe window)")
$report.Add('')
$report.Add('Pipeline category deltas over the whole run:')
$categories = @(
    'FEED_RECOGNIZED', 'ITEM_NODES_VISIBLE_0', 'ITEM_NODES_VISIBLE_1', 'ITEM_NODES_VISIBLE_2',
    'ITEM_NODES_VISIBLE_3_PLUS', 'ITEM_NODE_DOMINANT', 'ITEM_NODE_AMBIGUOUS', 'LABELS_EMPTY',
    'IDENTITY_LABELS_ALL_VOLATILE', 'SPONSORED_ITEM', 'HASH_AVAILABLE', 'FEED_REVALIDATION_FAILED',
    'OUTCOME_MISSING_KEY', 'OUTCOME_CANDIDATE', 'OUTCOME_COUNTED', 'OUTCOME_STATIONARY',
    'OUTCOME_DUPLICATE', 'OUTCOME_PERSISTENCE_UNAVAILABLE', 'ROOT_MISSING', 'ROOT_PACKAGE_CHANGED',
    'ITEM_SCAN_STARTED', 'ITEM_SCAN_QUEUED', 'WORKER_UNDER_250_MS', 'WORKER_250_TO_999_MS',
    'WORKER_1000_TO_1999_MS', 'WORKER_2000_MS_OR_MORE'
)
foreach ($name in $categories) {
    $report.Add(('  {0,-32} {1,6}' -f $name, (Get-Delta $baseline $afterBack $name)))
}

# Label-shape analysis: an ideal identity anchor changes about once per transition.
$transitions = $Swipes + $BackSwipes
$slots = @{}
$legacy = @{}
foreach ($line in @($labelText)) {
    $p = "$line".Split("`t")
    if ($p.Count -eq 9 -and $p[2] -eq 'LABEL') {
        $key = "$($p[3])`t$($p[4])`t$($p[5])`t$($p[6])"
        if (-not $slots.ContainsKey($key)) { $slots[$key] = @{ NEW = 0; SAME = 0; CHANGED = 0 } }
        $slots[$key][$p[7]] += [int]$p[8]
    } elseif ($p.Count -eq 6 -and $p[2] -eq 'LEGACY_SLOT') {
        $key = "slot $($p[3]) $($p[4])"
        $legacy[$key] = ($(if ($legacy.ContainsKey($key)) { $legacy[$key] } else { 0 })) + [int]$p[5]
    }
}
$report.Add('')
$report.Add('Shapes of the first four item labels (what the pre-filter identity used):')
foreach ($k in ($legacy.Keys | Sort-Object)) { $report.Add(('  {0,-34} {1,6}' -f $k, $legacy[$k])) }
$report.Add('')
$report.Add("Label slots (resource / scope / source / shape): CHANGED near $transitions suggests a per-item anchor")
$report.Add(('  {0,-70} {1,6} {2,6} {3,6}' -f 'slot', 'CHANGED', 'SAME', 'NEW'))
$slots.GetEnumerator() | Sort-Object { -$_.Value.CHANGED } | Select-Object -First 40 | ForEach-Object {
    $flag = if ($_.Value.CHANGED -ge 0.7 * $transitions -and $_.Value.CHANGED -le 1.3 * $transitions) { ' <- anchor?' } else { '' }
    $report.Add(('  {0,-70} {1,6} {2,6} {3,6}{4}' -f ($_.Key -replace "`t", ' / '), $_.Value.CHANGED, $_.Value.SAME, $_.Value.NEW, $flag))
}

$reportPath = Join-Path $OutDir 'report.txt'
$report | Set-Content -Encoding utf8 $reportPath
$report | ForEach-Object { Write-Host $_ }
Write-Host ''
Write-Host "Saved: $reportPath"
if ($Record) { Write-Host 'Screen recording saved beside the report for manual ground truth; delete it after review.' }
