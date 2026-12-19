param([int]$Port = 8080)
$ErrorActionPreference = 'Stop'
$workRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$distributionRoot = Join-Path $workRoot 'keycloak-distribution'
$distribution = Join-Path $distributionRoot 'keycloak-19.0.3'
$launcher = Join-Path $distribution 'bin\kc.bat'
if (-not (Test-Path -LiteralPath $launcher)) { throw "Keycloak 19 n'est pas extrait. Vérifiez d'abord le ZIP dans $PSScriptRoot." }
$logs = Join-Path $distributionRoot 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$env:KEYCLOAK_ADMIN = if ($env:KEYCLOAK_ADMIN) { $env:KEYCLOAK_ADMIN } else { 'admin' }
$env:KEYCLOAK_ADMIN_PASSWORD = if ($env:KEYCLOAK_ADMIN_PASSWORD) { $env:KEYCLOAK_ADMIN_PASSWORD } else { 'admin' }
$javaPath = (Get-Command java -ErrorAction Stop).Source
$env:JAVA_HOME = Split-Path -Parent (Split-Path -Parent $javaPath)
$env:JAVA_OPTS_APPEND = (($env:JAVA_OPTS_APPEND + ' -Dnet.bytebuddy.experimental=true').Trim())
$stdout = Join-Path $logs 'keycloak-server.stdout.log'
$stderr = Join-Path $logs 'keycloak-server.stderr.log'
$process = Start-Process -FilePath $launcher -ArgumentList @('start-dev', "--http-port=$Port") -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru
$process.Id | Set-Content -LiteralPath (Join-Path $logs 'keycloak.pid')
Write-Output "Keycloak 19.0.3 started as PID $($process.Id); URL http://localhost:$Port; log $stdout"
