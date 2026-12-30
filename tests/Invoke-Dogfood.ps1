#requires -Version 7.0
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/TestHelpers.ps1"
$repo = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $repo 'PSCaddy/PSCaddy.psd1') -Force
$caddy = Get-TestBinary
$folder = New-TestFolder
$web = Get-FreePort
do { $admin = Get-FreePort } while ($admin -eq $web)
do { $upstream = Get-FreePort } while ($upstream -in @($web,$admin))
$address = "127.0.0.1:$admin"
$url = "http://127.0.0.1:$web"
$path = Join-Path $folder 'caddy.json'
$native = @{ CaddyPath = $caddy; AdminAddress = $address }
$started = $false
try {
    New-CaddyResponseConfig -Body 'dogfood-one' -Port $web -AdminPort $admin |
        ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path -Encoding utf8
    Start-Caddy @native -ConfigPath $path -WhatIf
    Assert-PSCaddy (-not (Get-CaddyStatus -AdminAddress $address -TimeoutSec 1).Running) 'WhatIf starts no process'
    Assert-PSCaddy (-not (Get-CaddyStatus -AdminAddress $address -TimeoutSec 1).Running) 'Unique admin port is idle'
    $started = $true
    Start-Caddy @native -ConfigPath $path -Confirm:$false | Out-Host
    Assert-PSCaddy ((Invoke-RestMethod $url -TimeoutSec 5) -eq 'dogfood-one') 'Real HTTP response after start'
    Assert-PSCaddy ((Get-CaddyStatus -AdminAddress $address).Running) 'Status reports live admin API'
    $null = Get-CaddyConfig -AdminAddress $address
    $route = Get-CaddyConfig -AdminAddress $address -ApiPath 'apps/http/servers/local'
    Assert-PSCaddy ($route.listen[0] -eq "127.0.0.1:$web") 'Granular configuration query returns actual listener'
    New-CaddyResponseConfig -Body 'dogfood-two' -Port $web -AdminPort $admin |
        Set-CaddyConfig -AdminAddress $address -Confirm:$false | Out-Host
    Assert-PSCaddy ((Invoke-RestMethod $url -TimeoutSec 5) -eq 'dogfood-two') 'Live config pipeline changes actual response'
    'dogfood-static' | Set-Content -LiteralPath (Join-Path $folder 'index.html')
    New-CaddyFileServerConfig -Root $folder -Port $web -AdminPort $admin |
        ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path
    Update-CaddyConfig @native -ConfigPath $path -Confirm:$false | Out-Host
    Assert-PSCaddy ((Invoke-WebRequest $url -TimeoutSec 5).Content.Trim() -eq 'dogfood-static') 'Native reload serves a file from spaced directory'
    $config = New-CaddyReverseProxyConfig -Upstream "127.0.0.1:$upstream" -Port $web -AdminPort $admin
    $backend = New-CaddyResponseConfig -Body 'dogfood-proxy' -Port $upstream -AdminPort $admin
    $config.apps.http.servers['backend'] = $backend.apps.http.servers.local
    Set-CaddyConfig -Config $config -AdminAddress $address -Confirm:$false | Out-Host
    Assert-PSCaddy ((Invoke-RestMethod $url -TimeoutSec 5) -eq 'dogfood-proxy') 'Caddy reverse-proxies to a real second listener'
    Stop-Caddy @native -Confirm:$false | Out-Host
    Wait-CaddyStopped $address
    $started = $false
    Assert-PSCaddy (-not (Get-CaddyStatus -AdminAddress $address -TimeoutSec 1).Running) 'Graceful stop removes admin listener'
}
finally {
    if ($started -and (Get-CaddyStatus -AdminAddress $address -TimeoutSec 1).Running) {
        Stop-Caddy @native -Confirm:$false | Out-Host
        Wait-CaddyStopped $address
    }
}
$run = $null
try {
    $run = New-CaddyResponseConfig -Body 'pipeline-start' -Port $web -AdminPort $admin |
        Start-Caddy @native -LogDirectory (Join-Path $folder 'logs') -Confirm:$false
    Assert-PSCaddy ($run.ProcessId -gt 0) 'Direct object pipeline starts native Caddy without manual JSON'
    Assert-PSCaddy ((Invoke-RestMethod $url -TimeoutSec 5 -NoProxy) -eq 'pipeline-start') 'Object pipeline serves exact response'
    $rejected = $false
    try {
        New-CaddyResponseConfig -Body duplicate -Port $web -AdminPort $admin |
            Start-Caddy @native -Confirm:$false | Out-Null
    } catch { $rejected = $_.Exception.Message -match 'already in use' }
    Assert-PSCaddy $rejected 'Duplicate start rejects occupied admin port'
} finally {
    if ($run) {
        Stop-Caddy @native -Confirm:$false | Out-Null
        Wait-CaddyStopped $address
    }
}
Assert-PSCaddy (-not (Get-Process -Id $run.ProcessId -ErrorAction SilentlyContinue)) 'Exact child process exited'
Write-Host 'PSCaddy live dogfood complete.'

