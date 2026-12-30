# PSCaddy developer guide

PSCaddy wraps the official Caddy 2 executable and loopback HTTP administration API, not a reimplementation.

## Development

Use PowerShell 7 on Windows and run `task setup:test`, `task test` and `task dogfood`. The integration suite uses isolated free loopback ports and checks actual Caddy HTTP responses and cleanup.

## Configuration model

Get-CaddyConfig reads files or the live API into PowerShell objects. Start-Caddy and Set-CaddyConfig consume those objects. The private helper invokes the native adapter when Caddyfile input is used.

- [Repository and examples](https://github.com/RuchirChawdhry/PSCaddy)
- [Caddy documentation](https://caddyserver.com/docs/)
- [MIT license](https://github.com/RuchirChawdhry/PSCaddy/blob/main/LICENSE)
