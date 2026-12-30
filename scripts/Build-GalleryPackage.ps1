#requires -Version 7
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$release=Join-Path $root '.artifacts/release'
$stage=Join-Path $release ([guid]::NewGuid().ToString('N'))
$module=Join-Path $stage 'PSCaddy'
$null=New-Item -ItemType Directory -Force -Path $module
Copy-Item -LiteralPath (Join-Path $root 'PSCaddy/PSCaddy.psd1'),(Join-Path $root 'PSCaddy/PSCaddy.psm1'),(Join-Path $root 'PSCaddy/Public'),(Join-Path $root 'PSCaddy/Private'),(Join-Path $root 'LICENSE') -Destination $module -Recurse
$null=Test-ModuleManifest -Path (Join-Path $module 'PSCaddy.psd1')
Compress-PSResource -Path $module -DestinationPath $release -PassThru
