$ErrorActionPreference = 'Stop'
$logs = Join-Path $PSScriptRoot 'logs'
foreach ($name in @('inventory-service','order-service')) {
    $pidFile = Join-Path $logs "$name.pid"
    if (Test-Path -LiteralPath $pidFile) {
        $processId = [int](Get-Content -Raw -LiteralPath $pidFile)
        if (Get-Process -Id $processId -ErrorAction SilentlyContinue) { Stop-Process -Id $processId; Write-Output "$name stopped." }
        Remove-Item -LiteralPath $pidFile -Force
    }
}
