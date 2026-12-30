# Changelog

## v0.3.1

- Add Install-Caddy -WithModule for custom builds with upstream xcaddy.
- Accept multiple pinned or unpinned Go module paths, automatically verify xcaddy when necessary, validate registered modules and reuse matching custom binaries.
- Keep custom builds isolated from stock Caddy, bundled ZIPs and the Gallery package.
- Add a real plugin integration test and native Windows CI gate.

## v0.3

- Add idempotent Install-Caddy with official stable Windows download, SHA-256 verification, architecture detection and WhatIf.
- Automatically discover explicit, bundled, managed and PATH executables through one resolver.
- Provide two GitHub release ZIPs: module-only and Windows x64 bundled with Caddy 2.11.9 and its upstream license.
- PowerShell Gallery remains module-only.

## v0.2

First public GitHub release.

- Object-first configuration: load from Caddyfile, JSON or the live admin API with Get-CaddyConfig.
- Native PowerShell pipelines for configuration and startup; no manual JSON conversion.
- Start, stop, reload, status, validation, formatting and module inspection.
- Local-only HTTP response, static-file and reverse-proxy recipes.
- Bounded Windows background startup, duplicate-port protection and graceful cleanup.
- Repeatable native Windows validation and two live dogfood suites.

## v0.1.0

Local foundation and first complete native Caddy lifecycle tests.


