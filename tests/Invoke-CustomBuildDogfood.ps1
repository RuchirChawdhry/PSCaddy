#requires -Version 7
$ErrorActionPreference='Stop'
. "$PSScriptRoot/TestHelpers.ps1"
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'PSCaddy/PSCaddy.psd1') -Force
$folder=New-TestFolder
$target=Join-Path $folder 'isolated custom build'
$modules=@('github.com/caddy-dns/cloudflare@v0.2.4')
Install-Caddy -Version 2.11.9 -WithModule $modules -InstallDirectory $target -WhatIf
Assert-PSCaddy (-not(Test-Path -LiteralPath $target)) 'Custom WhatIf performs no download or directory creation'
$bad=$false
try{Install-Caddy -WithModule 'github.com/example/plugin=../../replacement' -InstallDirectory $target -WhatIf|Out-Null}catch{$bad=$true}
Assert-PSCaddy $bad 'Local replacement and arbitrary build arguments rejected'
$first=Install-Caddy -Version 2.11.9 -WithModule $modules -InstallDirectory $target -Confirm:$false
Assert-PSCaddy ($first.Custom -and $first.Status -eq 'Installed' -and $first.Version -eq [version]'2.11.9') 'Official xcaddy built a pinned custom Caddy binary'
Assert-PSCaddy (($first.Modules -join ',') -eq ($modules -join ',')) 'Build recipe returned'
Assert-PSCaddy (@(Get-CaddyModule | Where-Object module_name -eq 'dns.providers.cloudflare').Count -eq 1) 'Cloudflare plugin registered in the selected executable'
$hash=(Get-FileHash -LiteralPath $first.Path).Hash
$mtime=(Get-Item -LiteralPath $first.Path).LastWriteTimeUtc
$second=Install-Caddy -Version 2.11.9 -WithModule ($modules+$modules) -InstallDirectory $target
Assert-PSCaddy ($second.Status -eq 'AlreadyInstalled' -and $second.Path -eq $first.Path) 'Repeated equivalent module set reuses custom build'
Assert-PSCaddy (((Get-FileHash -LiteralPath $first.Path).Hash -eq $hash) -and ((Get-Item -LiteralPath $first.Path).LastWriteTimeUtc -eq $mtime)) 'Idempotent build unchanged'
$web=Get-FreePort; do{$admin=Get-FreePort}while($admin -eq $web)
$addr="127.0.0.1:$admin"; $run=$null
try {
    $run=New-CaddyResponseConfig -Body 'custom-caddy' -Port $web -AdminPort $admin | Start-Caddy -AdminAddress $addr -Confirm:$false -LogDirectory $folder
    Assert-PSCaddy ($run.CaddyPath -eq $first.Path) 'PSCaddy runs the exact custom executable'
    Assert-PSCaddy ((Invoke-RestMethod "http://127.0.0.1:$web" -TimeoutSec 5 -NoProxy) -eq 'custom-caddy') 'Custom executable serves real HTTP'
} finally {
    if($run){Stop-Caddy -AdminAddress $addr -Confirm:$false | Out-Null; Wait-CaddyStopped $addr}
}
Assert-PSCaddy (-not (Get-Process -Id $run.ProcessId -ErrorAction SilentlyContinue)) 'Custom executable stopped'
