[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'This test bootstrap targets Windows.' }
$arch = switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture) {
    X64 { 'amd64' }
    Arm64 { 'arm64' }
    default { throw 'Unsupported Windows architecture.' }
}
$repo = Split-Path -Parent $PSScriptRoot
$toolsPath = Join-Path $repo '.artifacts/tools'
$null = New-Item -ItemType Directory -Path $toolsPath -Force
$release = Invoke-RestMethod https://api.github.com/repos/caddyserver/caddy/releases/latest -TimeoutSec 30
$asset = @($release.assets | Where-Object name -Match "^caddy_.*_windows_${arch}\.zip$")
if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:[a-fA-F0-9]{64}$') { throw 'No unique official archive with SHA256 digest.' }
$zip = Join-Path $toolsPath 'caddy.zip'
Invoke-WebRequest -Uri $asset[0].browser_download_url -OutFile $zip -TimeoutSec 120
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $asset[0].digest.Substring(7)) { throw 'Caddy archive SHA256 mismatch.' }
$destination = Join-Path $toolsPath 'caddy'
Expand-Archive -LiteralPath $zip -DestinationPath $destination -Force
$binary = Join-Path $destination 'caddy.exe'
& $binary version
if ($LASTEXITCODE -ne 0) { throw 'Caddy executable could not run.' }
