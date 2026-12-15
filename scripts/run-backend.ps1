# Starts Django from the project root and explains missing setup or port conflicts.
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $projectRoot
$python = Join-Path $projectRoot '.venv\Scripts\python.exe'
if (!(Test-Path -LiteralPath $python)) {
    throw 'Python environment missing. Follow the first-time setup in README.md.'
}
if (!(Test-Path -LiteralPath 'backend\model\cnn_bilstm_B_hebrew_only.keras')) {
    throw 'Hebrew CNN-BiLSTM checkpoint missing. Restore backend/model/cnn_bilstm_B_hebrew_only.keras.'
}
Write-Host 'Starting Django at http://127.0.0.1:8000. Keep this window open.'
& $python -m django runserver 127.0.0.1:8000 --settings=backend.settings --noreload
if ($LASTEXITCODE -ne 0) {
    throw 'Django stopped. Read the error above. If port 8000 is busy, close the previous Django terminal.'
}
