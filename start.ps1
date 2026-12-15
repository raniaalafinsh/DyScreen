# Opens separate Django and React terminals for the local DyScreen development app.
$ErrorActionPreference = 'Stop'
$shell = (Get-Process -Id $PID).Path
foreach ($script in @('run-backend.ps1', 'run-web.ps1')) {
    $scriptPath = Join-Path $PSScriptRoot "scripts\$script"
    # Visible windows let the developer read errors and stop each server with Ctrl+C.
    Start-Process -FilePath $shell -ArgumentList @('-NoProfile', '-NoExit', '-File', ('"' + $scriptPath + '"'))
}
Write-Host 'Two server windows opened. Once React starts, visit http://127.0.0.1:9300.'
