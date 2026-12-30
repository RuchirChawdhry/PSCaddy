#requires -Version 7
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$manifest = Join-Path $root 'PSCaddy/PSCaddy.psd1'
$version = (Test-ModuleManifest -Path $manifest).Version.ToString()
$releaseDir = Join-Path $root '.artifacts/release'
$stage = Join-Path $releaseDir ([guid]::NewGuid().ToString('N'))
$modulePath = Join-Path $stage "PSCaddy/$version"
$null = New-Item -ItemType Directory -Force -Path $modulePath
Copy-Item -LiteralPath (Join-Path $root 'PSCaddy/PSCaddy.psd1'),(Join-Path $root 'PSCaddy/PSCaddy.psm1'),(Join-Path $root 'PSCaddy/Public'),(Join-Path $root 'PSCaddy/Private'),(Join-Path $root 'LICENSE') -Destination $modulePath -Recurse
$zip = Join-Path $releaseDir "PSCaddy-$version.zip"
Compress-Archive -LiteralPath (Join-Path $stage 'PSCaddy') -DestinationPath $zip -Force
$verify=Join-Path $releaseDir ('verify-'+[guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $zip -DestinationPath $verify
$installed = Join-Path $verify "PSCaddy/$version/PSCaddy.psd1"
$null = Test-ModuleManifest -Path $installed
Import-Module $installed -Force
if ((Get-Command -Module PSCaddy -CommandType Function).Count -ne 13) { throw 'Unexpected public command count.' }
Write-Output $zip
