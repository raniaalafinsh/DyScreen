# Run from any directory. Start Django and React before the web E2E step.
param([string]$FlutterCommand)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $projectRoot
$python = Join-Path $projectRoot '.venv\Scripts\python.exe'

& $python -m django test backend.tests --settings=backend.settings -v 2
if ($LASTEXITCODE -ne 0) { throw 'Django unit or integration tests failed.' }

$testImage = Join-Path $env:TEMP ("dyscreen-test-" + [guid]::NewGuid().ToString('N') + ".png")
$previousTestImage = $env:DYSCREEN_TEST_IMAGE
try {
    & $python -c 'import sys; from pathlib import Path; from backend.tests.fixtures import sample_image; Path(sys.argv[1]).write_bytes(sample_image())' $testImage
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the synthetic test fixture.' }
    $env:DYSCREEN_TEST_IMAGE = $testImage
    & node --preserve-symlinks --preserve-symlinks-main --test scripts/test-web-e2e.mjs
    if ($LASTEXITCODE -ne 0) { throw 'Web end-to-end tests failed.' }
} finally {
    $env:DYSCREEN_TEST_IMAGE = $previousTestImage
    if (Test-Path -LiteralPath $testImage) { Remove-Item -LiteralPath $testImage }
}
& node --preserve-symlinks --preserve-symlinks-main scripts/check-translations.cjs
if ($LASTEXITCODE -ne 0) { throw 'Translation checks failed.' }

if ($FlutterCommand) {
    $flutter = (Get-Command $FlutterCommand -CommandType Application).Source
} else {
    $flutterOnPath = Get-Command flutter -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $flutter = Join-Path $projectRoot '.local-sdk\flutter\bin\flutter.bat'
    if ($flutterOnPath) { $flutter = $flutterOnPath.Source }
}

if (!(Test-Path -LiteralPath $flutter -PathType Leaf)) {
    throw 'Flutter SDK not found. Install Flutter or pass -FlutterCommand with the path to flutter.bat.'
}
$flutterRoot = Split-Path (Split-Path $flutter -Parent) -Parent
if (Test-Path -LiteralPath (Join-Path $flutterRoot 'bin\internal\update_engine_version.ps1')) {
    Write-Host "Checking Flutter SDK Git metadata at $flutterRoot"
    & git -C $flutterRoot rev-parse --verify HEAD | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw 'Flutter widget tests could not start. Git cannot read this Flutter SDK checkout. Use a trusted Flutter SDK installed under your Windows account and pass its flutter.bat path with -FlutterCommand.'
    }
}
& $flutter test
if ($LASTEXITCODE -ne 0) { throw 'Flutter widget tests failed.' }
