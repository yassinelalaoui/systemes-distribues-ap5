$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$logs = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$apps = @(
    @{ Name='inventory-service'; Module='inventory-service' },
    @{ Name='order-service'; Module='order-service' }
)
foreach ($app in $apps) {
    $jar = Join-Path $project "$($app.Module)\target\$($app.Module)-1.0.0.jar"
    if (-not (Test-Path -LiteralPath $jar)) { throw "JAR not found; run mvn package first: $jar" }
    $stdout = Join-Path $logs "$($app.Name).stdout.log"
    $stderr = Join-Path $logs "$($app.Name).stderr.log"
    $arguments = "-jar `"$jar`""
    $process = Start-Process -FilePath (Get-Command java -ErrorAction Stop).Source -ArgumentList $arguments -WorkingDirectory (Split-Path -Parent $jar) -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru
    $process.Id | Set-Content -LiteralPath (Join-Path $logs "$($app.Name).pid")
    Write-Output "$($app.Name) started as PID $($process.Id)."
}
