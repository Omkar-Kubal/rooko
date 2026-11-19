$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Push-Location $root
try {
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency setup failed.' }
  flutter test --no-pub tool/store_screenshots/capture_test.dart --reporter expanded
  if ($LASTEXITCODE -ne 0) { throw 'Flutter screenshot capture failed.' }

  $destination = 'store/play/phone/en-US'
  $manifest = Get-Content -LiteralPath (Join-Path $destination 'manifest.json') -Raw | ConvertFrom-Json
  foreach ($entry in $manifest) {
    $name = [System.IO.Path]::GetFileNameWithoutExtension($entry.file)
    node tool/store_screenshots/encode.mjs "build/store_screenshots/$name.rgba" "$destination/$($entry.file)"
    if ($LASTEXITCODE -ne 0) { throw "PNG encoding failed: $name" }
  }

  node tool/store_screenshots/verify.mjs
  if ($LASTEXITCODE -ne 0) { throw 'Screenshot verification failed.' }
} finally {
  Pop-Location
}
