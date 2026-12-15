# Builds and starts the React website, which forwards analysis requests to Django.
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath (Join-Path $projectRoot 'react-web')
if (!(Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
    throw 'Node.js/npm is missing. Install Node.js, reopen the terminal, and try again.'
}
if (!(Test-Path -LiteralPath 'node_modules\react')) {
    throw 'React packages missing. Run npm install inside react-web first.'
}
& npm.cmd run build
if ($LASTEXITCODE -ne 0) {
    throw 'React build failed. Read the error above before starting the website.'
}
Write-Host 'Open http://127.0.0.1:9300. Keep this window and the Django window open.'
& npm.cmd start
if ($LASTEXITCODE -ne 0) {
    throw 'Website stopped. If port 9300 is busy, close the previous React terminal.'
}
