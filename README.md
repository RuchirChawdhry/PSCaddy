<img src="assets/logo.svg" width="100" height="100" alt="PSCaddy logo">

# PSCaddy

A PowerShell 7 interface for the official Caddy 2 web server on Windows 11. PSCaddy calls the existing native executable and local administration API; it does not implement a server, install services or change certificate trust. The Gallery package does not bundle Caddy.

[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/PSCaddy)](https://www.powershellgallery.com/packages/PSCaddy)
[![Windows validation](https://github.com/RuchirChawdhry/PSCaddy/actions/workflows/ci.yml/badge.svg)](https://github.com/RuchirChawdhry/PSCaddy/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

## Install

```powershell
Install-PSResource -Name PSCaddy -Scope CurrentUser
Import-Module PSCaddy
```

The Gallery module is lightweight. Install the official Caddy executable explicitly:

```powershell
Install-Caddy
Get-CaddyVersion
```

`Install-Caddy` reuses an existing executable or downloads the matching stable Windows
binary, verifies the official archive's SHA-256 digest, and installs under your
current user's local application data. Specify `-Version` for a pinned binary,
`-InstallDirectory` for a custom folder or `-WhatIf` to preview. A custom folder
is selected for the current module session; pass `-CaddyPath` in subsequent sessions.
No administrator access, PATH modification or import-time download.

Alternatively the [GitHub releases](https://github.com/RuchirChawdhry/PSCaddy/releases)
provide two ZIPs: module-only and Windows x64 bundled with the official Caddy executable
and its Apache 2.0 license. Unzip the `PSCaddy` folder into a module path or import
its versioned manifest directly. The bundled binary is discovered automatically.

## Custom Caddy builds

PSCaddy can compile trusted Caddy plugins directly into a custom executable via
[upstream xcaddy](https://github.com/caddyserver/xcaddy). Install a suitable Go
toolchain first (Caddy 2.11.9 requires Go 1.26 or later). Example:

```powershell
Install-Caddy -Version 2.11.9 -WithModule github.com/caddy-dns/cloudflare@v0.2.4
Get-CaddyModule | Where-Object module_name -eq 'dns.providers.cloudflare'
```

`-WithModule` accepts an array of Go module paths (optionally pinned with
`@version`). PSCaddy uses xcaddy on PATH or downloads and verifies the official
xcaddy 0.4.7 Windows binary; `-XcaddyPath` selects an existing tool explicitly.
Only compile plugins you trust: their code becomes part of Caddy.

Custom builds live in separate recipe-specific folders and do not overwrite
stock or bundled binaries. Repeating an identical recipe reuses the verified
binary. `-Force` rebuilds it. The chosen executable is used by PSCaddy for the
current module session; repeat the install command or provide `-CaddyPath`
after re-importing the module. Custom builds are never included in Gallery or
standard GitHub distributions.
## Quick start

With Caddy installed (via Install-Caddy, the bundled ZIP, or separately on PATH):

```powershell
Import-Module PSCaddy
Get-CaddyVersion
Get-CaddyModule | Where-Object module_name -like 'http.handlers.*'
Test-CaddyConfig ./Caddyfile
Get-CaddyConfig -Path ./Caddyfile
Format-CaddyConfig ./Caddyfile
Start-Caddy -ConfigPath ./Caddyfile
Get-CaddyStatus
Get-CaddyConfig
Update-CaddyConfig -ConfigPath ./Caddyfile  # Alias: Reload-Caddy
Stop-Caddy
```

Pass `-CaddyPath` to native commands if Caddy is not on PATH, and `-AdminAddress 127.0.0.1:2020` to target an explicitly configured alternate local admin port. Use a separate config and free ports when experimenting. For Windows services, manage Caddy with an external service manager and reload via its administration API.

## Local configuration recipes

Start Caddy directly from a PowerShell object, without writing a Caddyfile or JSON yourself:

```powershell
New-CaddyResponseConfig -Body 'Hello!' -Port 8080 -AdminPort 2020 |
    Start-Caddy -AdminAddress 127.0.0.1:2020
Stop-Caddy -AdminAddress 127.0.0.1:2020
```

`Start-Caddy` runs the real Caddy executable in the background, waits for its local administration endpoint, and returns the process ID and log directory. It rejects duplicate starts on an occupied admin port. 

```powershell
$config = New-CaddyFileServerConfig -Root C:\www -Port 8080 -AdminPort 2020
$config | Start-Caddy -AdminAddress 127.0.0.1:2020

New-CaddyResponseConfig -Body 'Hello from Caddy!' -Port 8080 -AdminPort 2020 |
    Set-CaddyConfig -AdminAddress 127.0.0.1:2020

Stop-Caddy -AdminAddress 127.0.0.1:2020
```

Also available: `New-CaddyReverseProxyConfig -Upstream 127.0.0.1:3000 -Port 8080`. Recipes bind only to loopback, use plain HTTP, and disable autosave. Native custom configurations retain Caddy's own semantics. Never expose the admin endpoint to untrusted clients. Changes made through the live admin API do not edit a source Caddyfile.

## PowerShell object configuration

`Get-CaddyConfig` returns the same kind of native PowerShell object whether reading
the live instance, a Caddyfile, or a JSON file. File conversion is internal.

```powershell
$config = Get-CaddyConfig -Path ./Caddyfile
$config | Start-Caddy
$live = Get-CaddyConfig
$live | Set-CaddyConfig
Get-CaddyConfig -ApiPath apps/http
```
## Local development

```powershell
task setup:test
task test
task dogfood
```

The bootstrap checks the SHA-256 digest of the official Windows binary. Local generated files and the test Caddy binary are ignored by Git. Download either a lightweight or standalone versioned module ZIP from the [GitHub releases](https://github.com/RuchirChawdhry/PSCaddy/releases).

[Caddy command line](https://caddyserver.com/docs/command-line) · [Caddy admin API](https://caddyserver.com/docs/api)




## Repository layout

- PSCaddy/: module manifest and public/private cmdlets.
- scripts/: native Caddy bootstrap and release packaging.
- 	ests/: verification and real loopback dogfooding.
- docs/: architecture, checkpoints and guides.
- wiki/: wiki source.

[MIT license](LICENSE) · [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md)


[PowerShell Gallery](https://www.powershellgallery.com/packages/PSCaddy) · [Documentation](https://ruchirchawdhry.github.io/PSCaddy/) · [Wiki](https://github.com/RuchirChawdhry/PSCaddy/wiki) · [Release feed](https://ruchirchawdhry.github.io/PSCaddy/feed.rss)

