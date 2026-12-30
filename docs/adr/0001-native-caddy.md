# ADR 0001: Keep Caddy native

**Accepted:** PSCaddy wraps upstream Caddy 2 through its CLI and loopback admin API. Core configuration is a PowerShell object; native serialization and parsing remain internal. Do not bundle or rewrite Caddy. Explicit separate installation preserves compatibility with custom Caddy builds and minimizes package footprint.
