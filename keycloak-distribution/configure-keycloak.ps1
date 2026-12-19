param(
    [string]$BaseUrl = 'http://localhost:8080',
    [string]$AdminUser = $(if ($env:KEYCLOAK_ADMIN) { $env:KEYCLOAK_ADMIN } else { 'admin' }),
    [string]$AdminPassword = $(if ($env:KEYCLOAK_ADMIN_PASSWORD) { $env:KEYCLOAK_ADMIN_PASSWORD } else { 'admin' })
)
$ErrorActionPreference = 'Stop'
$realmName = 'glsid'
$headers = @{}
$tokenResponse = Invoke-RestMethod -Method Post -Uri "$BaseUrl/realms/master/protocol/openid-connect/token" -ContentType 'application/x-www-form-urlencoded' -Body @{
    grant_type='password'; client_id='admin-cli'; username=$AdminUser; password=$AdminPassword
}
$headers.Authorization = "Bearer $($tokenResponse.access_token)"
$adminBase = "$BaseUrl/admin/realms/$realmName"

try { $realm = Invoke-RestMethod -Method Get -Uri $adminBase -Headers $headers }
catch {
    if ($_.Exception.Response.StatusCode.value__ -ne 404) { throw }
    $realm = $null
}
if (-not $realm) {
    $realmBody = @{ realm=$realmName; enabled=$true; displayName='GLSID — démonstration OAuth2 / OpenID Connect' } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$BaseUrl/admin/realms" -Headers $headers -ContentType 'application/json' -Body $realmBody | Out-Null
    $realm = Invoke-RestMethod -Method Get -Uri $adminBase -Headers $headers
}

foreach ($roleName in @('USER','ADMIN')) {
    $role = $null
    try { $role = Invoke-RestMethod -Method Get -Uri "$adminBase/roles/$roleName" -Headers $headers }
    catch { if ($_.Exception.Response.StatusCode.value__ -ne 404) { throw } }
    if (-not $role) {
        $roleBody = @{ name=$roleName; description="Rôle de démonstration $roleName" } | ConvertTo-Json
        Invoke-RestMethod -Method Post -Uri "$adminBase/roles" -Headers $headers -ContentType 'application/json' -Body $roleBody | Out-Null
    }
}

function Ensure-Client([hashtable]$Body) {
    $clients = Invoke-RestMethod -Method Get -Uri "$adminBase/clients?clientId=$([uri]::EscapeDataString($Body.clientId))" -Headers $headers
    if ($clients.Count -gt 0) {
        $id = $clients[0].id
        Invoke-RestMethod -Method Put -Uri "$adminBase/clients/$id" -Headers $headers -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 8) | Out-Null
        return $id
    }
    Invoke-RestMethod -Method Post -Uri "$adminBase/clients" -Headers $headers -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 8) | Out-Null
    $created = Invoke-RestMethod -Method Get -Uri "$adminBase/clients?clientId=$([uri]::EscapeDataString($Body.clientId))" -Headers $headers
    return $created[0].id
}

$angularClientId = Ensure-Client @{
    clientId='ecom-angular-client'; name='Angular application'; protocol='openid-connect'; enabled=$true
    publicClient=$true; standardFlowEnabled=$true; directAccessGrantsEnabled=$true; serviceAccountsEnabled=$false
    redirectUris=@('http://localhost:4200/*'); webOrigins=@('http://localhost:4200')
}
$serviceClientUuid = Ensure-Client @{
    clientId='ecom-service-client'; name='Postman client credentials'; protocol='openid-connect'; enabled=$true
    publicClient=$false; clientAuthenticatorType='client-secret'; standardFlowEnabled=$false; directAccessGrantsEnabled=$false; serviceAccountsEnabled=$true
}

$roleObjects = @(
    (Invoke-RestMethod -Method Get -Uri "$adminBase/roles/USER" -Headers $headers),
    (Invoke-RestMethod -Method Get -Uri "$adminBase/roles/ADMIN" -Headers $headers)
)
function Ensure-User([string]$Username, [string]$RoleName) {
    $existing = Invoke-RestMethod -Method Get -Uri "$adminBase/users?username=$([uri]::EscapeDataString($Username))&exact=true" -Headers $headers
    if ($existing.Count -gt 0) { $user = $existing[0] }
    else {
        $label = if ($Username -eq 'user1') { 'One' } else { 'Two' }
        $body = @{ username=$Username; firstName='User'; lastName=$label; email="$Username@example.test"; enabled=$true; emailVerified=$true } | ConvertTo-Json
        Invoke-RestMethod -Method Post -Uri "$adminBase/users" -Headers $headers -ContentType 'application/json' -Body $body | Out-Null
        $user = (Invoke-RestMethod -Method Get -Uri "$adminBase/users?username=$([uri]::EscapeDataString($Username))&exact=true" -Headers $headers)[0]
    }
    $credential = @{ type='password'; value='12341234'; temporary=$false } | ConvertTo-Json
    Invoke-RestMethod -Method Put -Uri "$adminBase/users/$($user.id)/reset-password" -Headers $headers -ContentType 'application/json' -Body $credential | Out-Null
    $role = $roleObjects | Where-Object name -eq $RoleName
    $assigned = Invoke-RestMethod -Method Get -Uri "$adminBase/users/$($user.id)/role-mappings/realm" -Headers $headers
    if ($role.id -notin $assigned.id) {
        Invoke-RestMethod -Method Post -Uri "$adminBase/users/$($user.id)/role-mappings/realm" -Headers $headers -ContentType 'application/json' -Body (ConvertTo-Json -InputObject @($role) -Depth 6 -Compress) | Out-Null
    }
}
Ensure-User 'user1' 'USER'
Ensure-User 'user2' 'ADMIN'

$serviceAccount = Invoke-RestMethod -Method Get -Uri "$adminBase/clients/$serviceClientUuid/service-account-user" -Headers $headers
$assignedServiceRoles = Invoke-RestMethod -Method Get -Uri "$adminBase/users/$($serviceAccount.id)/role-mappings/realm" -Headers $headers
$adminRole = $roleObjects | Where-Object name -eq 'ADMIN'
if ($adminRole.id -notin $assignedServiceRoles.id) {
    Invoke-RestMethod -Method Post -Uri "$adminBase/users/$($serviceAccount.id)/role-mappings/realm" -Headers $headers -ContentType 'application/json' -Body (ConvertTo-Json -InputObject @($adminRole) -Depth 6 -Compress) | Out-Null
}

$old = [ordered]@{ accessTokenLifespan=$realm.accessTokenLifespan; ssoSessionIdleTimeout=$realm.ssoSessionIdleTimeout }
$realm.accessTokenLifespan = 120
$realm.ssoSessionIdleTimeout = 600
Invoke-RestMethod -Method Put -Uri $adminBase -Headers $headers -ContentType 'application/json' -Body ($realm | ConvertTo-Json -Depth 20) | Out-Null
$after = Invoke-RestMethod -Method Get -Uri $adminBase -Headers $headers
$lifetimeEvidence = [ordered]@{
    source='Keycloak Admin REST API'; realm=$realmName; changedAt=(Get-Date).ToString('o')
    before=$old; after=[ordered]@{ accessTokenLifespan=$after.accessTokenLifespan; ssoSessionIdleTimeout=$after.ssoSessionIdleTimeout }
    note="ssoSessionIdleTimeout borne la durée d’inactivité dont dépend le refresh token; la durée réelle figure également dans la réponse OAuth2 testée avec Postman."
}
$out = Join-Path (Split-Path -Parent $PSScriptRoot) 'evidence\keycloak-token-lifetimes.json'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out) | Out-Null
$lifetimeEvidence | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $out -Encoding UTF8

$secretResponse = Invoke-RestMethod -Method Get -Uri "$adminBase/clients/$serviceClientUuid/client-secret" -Headers $headers
$envTemplate = Join-Path (Split-Path -Parent $PSScriptRoot) 'postman\postman-environment.template.json'
$envLocal = Join-Path (Split-Path -Parent $PSScriptRoot) 'postman\postman-environment.local.json'
$environment = Get-Content -Raw -LiteralPath $envTemplate | ConvertFrom-Json
($environment.values | Where-Object key -eq 'service_client_secret').value = $secretResponse.value
$environment | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $envLocal -Encoding UTF8

Write-Output "Realm: $realmName"
Write-Output "Clients: ecom-angular-client (public), ecom-service-client (confidential); client secret saved only in ignored local Postman environment."
Write-Output 'Users: user1 → USER; user2 → ADMIN; service account → ADMIN.'
Write-Output "Lifetimes: access $($old.accessTokenLifespan)s → $($after.accessTokenLifespan)s; session idle/refresh bound $($old.ssoSessionIdleTimeout)s → $($after.ssoSessionIdleTimeout)s."
