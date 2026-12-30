# Object-first configuration

Install Caddy separately and ensure caddy.exe is on PATH. Read from a Caddyfile or native JSON with Get-CaddyConfig -Path, then pass the returned object into Start-Caddy or Set-CaddyConfig.

```powershell
New-CaddyResponseConfig -Body 'Hello!' -Port 8080 | Start-Caddy
Get-CaddyConfig
Stop-Caddy
```

The default admin endpoint is loopback. To use another port, configure it consistently with -AdminAddress.
