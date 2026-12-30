#requires -Version 7.0
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/TestHelpers.ps1"
$repo = Split-Path -Parent $PSScriptRoot
$module = Join-Path $repo 'PSCaddy/PSCaddy.psd1'
$null = Test-ModuleManifest -Path $module
Import-Module $module -Force
$caddy = Get-TestBinary
$exports = @(Get-Command -Module PSCaddy | Select-Object -ExpandProperty Name)
$expected = 'Install-Caddy','Get-CaddyVersion','Get-CaddyModule','Test-CaddyConfig','Format-CaddyConfig','Start-Caddy','Stop-Caddy','Update-CaddyConfig','Reload-Caddy','Get-CaddyStatus','Get-CaddyConfig','Set-CaddyConfig','New-CaddyFileServerConfig','New-CaddyReverseProxyConfig','New-CaddyResponseConfig'
Assert-PSCaddy (@(Compare-Object $expected $exports).Count -eq 0) 'Only intended public functions exported'
Assert-PSCaddy (-not ($exports -contains 'ConvertTo-CaddyJson')) 'ConvertTo-CaddyJson is not exported'
Assert-PSCaddy ((Get-CaddyVersion -CaddyPath $caddy).Major -ge 2) 'Official Caddy 2 version parsed'
Assert-PSCaddy (@(Get-CaddyModule -CaddyPath $caddy).Count -gt 0) 'Native modules returned'
$folder = New-TestFolder
$path = Join-Path $folder 'Caddyfile with spaces'
$web = Get-FreePort
do { $admin = Get-FreePort } while ($admin -eq $web)
@"
{
    admin 127.0.0.1:$admin
    persist_config off
}
http://127.0.0.1:$web {
respond "test"
}
"@ | Set-Content -LiteralPath $path -Encoding utf8
$initial = Get-Content -LiteralPath $path -Raw
Assert-PSCaddy (Test-CaddyConfig -Path $path -CaddyPath $caddy) 'Caddyfile validates with spaces in path'
$adapted = Get-CaddyConfig -Path $path -CaddyPath $caddy
Assert-PSCaddy ($adapted -is [PSCustomObject]) 'Get-CaddyConfig -Path returns PSCustomObject for Caddyfile'
Assert-PSCaddy ($null -ne $adapted.apps.http) 'Caddyfile adapts to structured JSON'
$formatted = Format-CaddyConfig -Path $path -CaddyPath $caddy
Assert-PSCaddy ($formatted -is [string] -and $formatted.Length -gt 0) 'Format preview returns text'
Assert-PSCaddy ((Get-Content -LiteralPath $path -Raw) -ceq $initial) 'Format preview preserves source'
Format-CaddyConfig -Path $path -CaddyPath $caddy -Write -WhatIf
Assert-PSCaddy ((Get-Content -LiteralPath $path -Raw) -ceq $initial) 'WhatIf preserves source'
Format-CaddyConfig -Path $path -CaddyPath $caddy -Write -Confirm:$false
Assert-PSCaddy (Test-CaddyConfig -Path $path -CaddyPath $caddy) 'Formatted Caddyfile remains valid'
$bad = Join-Path $folder 'invalid.json'
Set-Content -LiteralPath $bad -Value '{invalid json'
$rejected = $false
try { Test-CaddyConfig -Path $bad -CaddyPath $caddy | Out-Null } catch { $rejected = $true }
Assert-PSCaddy $rejected 'Invalid configuration produces terminating failure'
$rejected = $false
try { Get-CaddyStatus -AdminAddress '192.168.1.2:2019' | Out-Null } catch { $rejected = $true }
Assert-PSCaddy $rejected 'Non-loopback admin address rejected without connection'
# Get-CaddyConfig -Path with native JSON file (no Caddy needed)
$jsonFile = Join-Path $folder 'native-config.json'
$fixtureJson = New-CaddyResponseConfig -Body 'hello' -Port $web -AdminPort $admin
$fixtureJson | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $jsonFile -Encoding utf8
$fromJson = Get-CaddyConfig -Path $jsonFile
Assert-PSCaddy ($fromJson -is [PSCustomObject]) 'Get-CaddyConfig -Path returns PSCustomObject for JSON file'
Assert-PSCaddy ($null -ne $fromJson.apps.http) 'Native JSON file parsed without Caddy'
# Get-CaddyConfig -Path with malformed JSON file
$badJson = Join-Path $folder 'malformed.json'
Set-Content -LiteralPath $badJson -Value '{invalid json'
$rejected = $false
try { Get-CaddyConfig -Path $badJson | Out-Null } catch { $rejected = $true }
Assert-PSCaddy $rejected 'Get-CaddyConfig -Path rejects malformed JSON file'
# Get-CaddyConfig -Path with missing file
$rejected = $false
try { Get-CaddyConfig -Path (Join-Path $folder 'nonexistent.json') | Out-Null } catch { $rejected = $true }
Assert-PSCaddy $rejected 'Get-CaddyConfig -Path rejects missing file'
$fixtures = @(
    (New-CaddyResponseConfig -Body 'hello' -Port $web -AdminPort $admin)
    (New-CaddyFileServerConfig -Root $folder -Port $web -AdminPort $admin)
    (New-CaddyReverseProxyConfig -Upstream '127.0.0.1:8000' -Port $web -AdminPort $admin)
)
foreach ($fixture in $fixtures) {
    $p = Join-Path $folder ("config-" + [guid]::NewGuid().ToString('N') + '.json')
    $fixture | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $p -Encoding utf8
    Assert-PSCaddy (Test-CaddyConfig -Path $p -CaddyPath $caddy) 'Recipe accepted by actual Caddy validator'
}
Write-Host 'PSCaddy validation complete.'

