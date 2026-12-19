$ErrorActionPreference = 'Stop'
$workRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$pidFile = Join-Path $workRoot 'keycloak-distribution\logs\keycloak.pid'
if (Test-Path -LiteralPath $pidFile) {
    $keycloakPid = [int](Get-Content -Raw -LiteralPath $pidFile)
    $process = Get-Process -Id $keycloakPid -ErrorAction SilentlyContinue
    if ($process) { Stop-Process -Id $keycloakPid; Write-Output "Keycloak process $keycloakPid stopped." }
    Remove-Item -LiteralPath $pidFile -Force
} else { Write-Output 'No Keycloak PID file found.' }
