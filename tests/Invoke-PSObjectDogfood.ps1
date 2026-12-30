#requires -Version 7
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. "$root/tests/TestHelpers.ps1"
Import-Module "$root/PSCaddy/PSCaddy.psd1" -Force
$caddy=Get-TestBinary
$web=Get-FreePort
do {$admin=Get-FreePort} while ($admin -eq $web)
$address="127.0.0.1:$admin"
$folder=New-TestFolder
$file=Join-Path $folder 'Caddyfile with spaces'
@"
{
    admin 127.0.0.1:$admin
    persist_config off
}
http://127.0.0.1:$web {
    bind 127.0.0.1
    respond "pso-dogfood"
}
"@ | Set-Content -LiteralPath $file -Encoding utf8
$fromFile=Get-CaddyConfig -Path $file -CaddyPath $caddy
Assert-PSCaddy ($fromFile -is [pscustomobject]) 'Caddyfile returns PowerShell object'
$jsonPath=Join-Path $folder 'native config.json'
$fromFile | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $jsonPath -Encoding utf8
$fromJson=Get-CaddyConfig -Path $jsonPath -CaddyPath 'not-present-caddy.exe'
Assert-PSCaddy ($fromJson -is [pscustomobject]) 'Native JSON read without Caddy executable'
$run=$null
try {
    $run = $fromFile | Start-Caddy -CaddyPath $caddy -AdminAddress $address -LogDirectory $folder -Confirm:$false
    Assert-PSCaddy ((Invoke-RestMethod "http://127.0.0.1:$web" -TimeoutSec 5 -NoProxy) -eq 'pso-dogfood') 'Caddyfile object piped directly into Start-Caddy'
    $live=Get-CaddyConfig -AdminAddress $address
    Assert-PSCaddy ($live -is [pscustomobject]) 'Live config is a PowerShell object'
    $live.apps.http.servers.srv0.routes[0].handle[0].routes[0].handle[0].body='pso-edited'
    $live | Set-CaddyConfig -AdminAddress $address -Confirm:$false | Out-Null
    Assert-PSCaddy ((Invoke-RestMethod "http://127.0.0.1:$web" -TimeoutSec 5 -NoProxy) -eq 'pso-edited') 'Object property mutation and live application work'
    Assert-PSCaddy ($null -ne (Get-CaddyConfig -AdminAddress $address -ApiPath 'apps/http').servers) 'Granular API query remains supported'
} finally {
    if($run){Stop-Caddy -CaddyPath $caddy -AdminAddress $address -Confirm:$false | Out-Null; Wait-CaddyStopped $address}
}
Assert-PSCaddy (-not (Get-Process -Id $run.ProcessId -ErrorAction SilentlyContinue)) 'Native child exited'
Assert-PSCaddy (-not (Get-Command ConvertTo-CaddyJson -ErrorAction SilentlyContinue)) 'Former converter is not exposed'

