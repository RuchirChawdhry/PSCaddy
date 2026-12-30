#requires -Version 7
$ErrorActionPreference='Stop'
. "$PSScriptRoot/TestHelpers.ps1"
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'PSCaddy/PSCaddy.psd1') -Force
$folder=New-TestFolder
$target=Join-Path $folder 'isolated Caddy install'
Install-Caddy -Version 2.11.9 -InstallDirectory $target -WhatIf
Assert-PSCaddy (-not(Test-Path -LiteralPath $target)) 'WhatIf performs no install or directory creation'
$first=Install-Caddy -Version 2.11.9 -InstallDirectory $target -Confirm:$false
Assert-PSCaddy ($first.Status -eq 'Installed' -and $first.Version -eq [version]'2.11.9') 'Official binary downloaded and digest verified'
Assert-PSCaddy (Test-Path -LiteralPath (Join-Path $target 'Caddy-LICENSE')) 'Upstream Apache license included'
Assert-PSCaddy ((Get-CaddyVersion).Version -eq $first.Version) 'All native commands discover installed Caddy without explicit CaddyPath'
$hash=(Get-FileHash -LiteralPath $first.Path).Hash
$mtime=(Get-Item -LiteralPath $first.Path).LastWriteTimeUtc
$second=Install-Caddy -Version 2.11.9 -InstallDirectory $target
Assert-PSCaddy ($second.Status -eq 'AlreadyInstalled' -and $second.Path -eq $first.Path) 'Second installation is idempotent'
Assert-PSCaddy (((Get-FileHash -LiteralPath $first.Path).Hash -eq $hash) -and ((Get-Item -LiteralPath $first.Path).LastWriteTimeUtc -eq $mtime)) 'Existing executable was not replaced'
$web=Get-FreePort; do{$admin=Get-FreePort}while($admin -eq $web)
$addr="127.0.0.1:$admin"; $run=$null
try {
    $run=New-CaddyResponseConfig -Body 'installed-caddy' -Port $web -AdminPort $admin | Start-Caddy -AdminAddress $addr -LogDirectory $folder -Confirm:$false
    Assert-PSCaddy ((Invoke-RestMethod "http://127.0.0.1:$web" -TimeoutSec 5 -NoProxy) -eq 'installed-caddy') 'Installed Caddy runs through PSCaddy without executable path'
} finally {
    if($run){Stop-Caddy -AdminAddress $addr -Confirm:$false | Out-Null; Wait-CaddyStopped $addr}
}
Assert-PSCaddy (-not (Get-Process -Id $run.ProcessId -ErrorAction SilentlyContinue)) 'Installed Caddy stops cleanly'
