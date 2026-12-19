$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$environmentPath = Join-Path $project 'postman\postman-environment.local.json'
$envDoc = Get-Content -Raw -LiteralPath $environmentPath | ConvertFrom-Json
function Get-EnvValue([string]$Key) { return ($envDoc.values | Where-Object key -eq $Key).value }
function Decode-Jwt([string]$Token) {
    $payload = $Token.Split('.')[1].Replace('-', '+').Replace('_', '/')
    switch ($payload.Length % 4) { 2 { $payload += '==' } 3 { $payload += '=' } }
    return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
}
$base = Get-EnvValue 'base_url'
$realm = Get-EnvValue 'realm'
$tokenUrl = "$base/realms/$realm/protocol/openid-connect/token"
$publicClient = Get-EnvValue 'angular_client_id'
$userToken = Invoke-RestMethod -Method Post -Uri $tokenUrl -ContentType 'application/x-www-form-urlencoded' -Body @{
    grant_type='password'; client_id=$publicClient; username=(Get-EnvValue 'username'); password=(Get-EnvValue 'password')
}
$access = Decode-Jwt $userToken.access_token
$refresh = Decode-Jwt $userToken.refresh_token
if ($access.preferred_username -ne (Get-EnvValue 'username')) { throw 'Password grant returned a different user.' }
if ('USER' -notin $access.realm_access.roles) { throw 'The user token has no USER realm role.' }
if ($userToken.expires_in -ne 120) { throw "Expected 120-second access token after realm change; got $($userToken.expires_in)." }
if ($userToken.refresh_expires_in -gt 600) { throw "Refresh lifetime exceeds configured 600 seconds: $($userToken.refresh_expires_in)." }

$refreshResponse = Invoke-RestMethod -Method Post -Uri $tokenUrl -ContentType 'application/x-www-form-urlencoded' -Body @{
    grant_type='refresh_token'; client_id=$publicClient; refresh_token=$userToken.refresh_token
}
$refreshedAccess = Decode-Jwt $refreshResponse.access_token
if ($refreshedAccess.preferred_username -ne (Get-EnvValue 'username')) { throw 'Refresh token returned a different user.' }

$serviceToken = Invoke-RestMethod -Method Post -Uri $tokenUrl -ContentType 'application/x-www-form-urlencoded' -Body @{
    grant_type='client_credentials'; client_id=(Get-EnvValue 'service_client_id'); client_secret=(Get-EnvValue 'service_client_secret')
}
$clientClaims = Decode-Jwt $serviceToken.access_token
if ($clientClaims.azp -ne (Get-EnvValue 'service_client_id')) { throw 'Client credentials token has an unexpected authorized party.' }
if ('ADMIN' -notin $clientClaims.realm_access.roles) { throw 'The service-account token has no ADMIN role.' }

$evidence = [ordered]@{
    realm=$realm; tokenEndpoint=$tokenUrl; verifiedAt=(Get-Date).ToString('o')
    passwordGrant=[ordered]@{ username=$access.preferred_username; authorizedParty=$access.azp; issuedAt=[DateTimeOffset]::FromUnixTimeSeconds([long]$access.iat).ToString('o'); expiresAt=[DateTimeOffset]::FromUnixTimeSeconds([long]$access.exp).ToString('o'); expiresInSeconds=$userToken.expires_in; roles=$access.realm_access.roles; scopes=$access.scope }
    refreshToken=[ordered]@{ tokenType=$refresh.typ; issuer=$refresh.iss; issuedAt=[DateTimeOffset]::FromUnixTimeSeconds([long]$refresh.iat).ToString('o'); expiresAt=[DateTimeOffset]::FromUnixTimeSeconds([long]$refresh.exp).ToString('o'); expiresInSeconds=$userToken.refresh_expires_in; audience=$refresh.aud }
    refreshGrant=[ordered]@{ username=$refreshedAccess.preferred_username; issuedAt=[DateTimeOffset]::FromUnixTimeSeconds([long]$refreshedAccess.iat).ToString('o'); expiresInSeconds=$refreshResponse.expires_in }
    clientCredentials=[ordered]@{ authorizedParty=$clientClaims.azp; serviceAccount=$clientClaims.preferred_username; roles=$clientClaims.realm_access.roles; expiresInSeconds=$serviceToken.expires_in }
}
$out = Join-Path $project 'evidence\keycloak-token-checks.json'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out) | Out-Null
$evidence | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $out -Encoding UTF8
$evidence | ConvertTo-Json -Depth 6
Write-Output 'Token-flow checks: PASS. Raw JWTs and client secret were not written to evidence.'
