#requires -Version 7
[CmdletBinding()]
param(
    # Stable, known-tested official executable version for the bundled ZIP.
    [ValidatePattern('^\d+\.\d+\.\d+$')][string]$CaddyVersion='2.11.9'
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$manifest=Join-Path $root 'PSCaddy/PSCaddy.psd1'
$metadata=Test-ModuleManifest -Path $manifest
$version=$metadata.Version.ToString()
$expected=@($metadata.ExportedFunctions.Keys | Sort-Object)
$releaseDir=Join-Path $root '.artifacts/release'
$null=New-Item -ItemType Directory -Path $releaseDir -Force
$stage=Join-Path $releaseDir ([guid]::NewGuid().ToString('N'))
$modulePath=Join-Path $stage "PSCaddy/$version"
$null=New-Item -ItemType Directory -Force -Path $modulePath
Copy-Item -LiteralPath (Join-Path $root 'PSCaddy/PSCaddy.psd1'),(Join-Path $root 'PSCaddy/PSCaddy.psm1'),(Join-Path $root 'PSCaddy/Public'),(Join-Path $root 'PSCaddy/Private'),(Join-Path $root 'LICENSE') -Destination $modulePath -Recurse
$zip=Join-Path $releaseDir "PSCaddy-$version.zip"
Compress-Archive -LiteralPath (Join-Path $stage 'PSCaddy') -DestinationPath $zip -Force
$verify=Join-Path $releaseDir ('verify-'+[guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $zip -DestinationPath $verify
$installed=Join-Path $verify "PSCaddy/$version/PSCaddy.psd1"
$null=Test-ModuleManifest -Path $installed
Import-Module $installed -Force
$actual=@(Get-Command -Module PSCaddy -CommandType Function | Select-Object -ExpandProperty Name | Sort-Object)
if (Compare-Object $expected $actual) { throw 'Unexpected module-only exports.' }
if (Get-ChildItem -LiteralPath $verify -Recurse -Filter caddy.exe) { throw 'Module-only archive contains Caddy.' }

# Bundle the official verified executable and upstream license/notice in a separate archive.
$bin=Join-Path $modulePath 'bin'
$upstream=Install-Caddy -Version $CaddyVersion -InstallDirectory $bin -Confirm:$false
if ($upstream.Version.ToString() -ne $CaddyVersion) { throw 'Unexpected bundled Caddy version.' }
$architecture=switch ($upstream.Architecture) { amd64 { 'x64' } arm64 { 'arm64' } default { throw 'Unsupported architecture' } }
$bundle=Join-Path $releaseDir "PSCaddy-$version-windows-$architecture-bundled.zip"
Compress-Archive -LiteralPath (Join-Path $stage 'PSCaddy') -DestinationPath $bundle -Force
$bundleVerification=Join-Path $releaseDir ('verify-bundled-'+[guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $bundle -DestinationPath $bundleVerification
$bundledManifest=Join-Path $bundleVerification "PSCaddy/$version/PSCaddy.psd1"
$bundledExe=Join-Path $bundleVerification "PSCaddy/$version/bin/caddy.exe"
if (-not(Test-Path -LiteralPath (Join-Path (Split-Path -Parent $bundledExe) 'Caddy-LICENSE'))) { throw 'Bundled archive missing upstream license.' }
Remove-Module PSCaddy -Force
Import-Module $bundledManifest -Force
$selected=Install-Caddy
if ($selected.Status -ne 'AlreadyInstalled' -or $selected.Path -ne $bundledExe -or $selected.Version.ToString() -ne $CaddyVersion) { throw 'Bundled executable not automatically discovered.' }
if ((Get-CaddyVersion).Version.ToString() -ne $CaddyVersion) { throw 'Bundled executable smoke test failed.' }
Write-Output $zip
Write-Output $bundle
