<#
.SYNOPSIS
    Creates a minimal local-only Caddy JSON config that reverse-proxies to an upstream over plain HTTP.

.DESCRIPTION
    New-CaddyReverseProxyConfig builds a minimal, structured Caddy JSON configuration as a native
    PowerShell hashtable for the Caddy 'reverse_proxy' handler, following the standard Caddy JSON
    schema at https://caddyserver.com/docs/json/apps/http/.

    This is a local-only recipe:
    - The HTTP server binds to 127.0.0.1:<Port> only, using plain HTTP (no TLS).
    - The admin endpoint binds to 127.0.0.1:<AdminPort> (default 2019), and admin.config.persist
      is set to false so that loading this demo config does not alter Caddy's autosaved config.

    The returned object can be piped to ConvertTo-Json or Set-CaddyConfig. For custom or fully
    native Caddy configurations, use the core PSCaddy module directly.

.PARAMETER Upstream
    Upstream address in 'host:port' format, for example 'localhost:8080' or '127.0.0.1:3000'.

.PARAMETER Port
    Local TCP port for the HTTP server (1-65535).

.PARAMETER AdminPort
    Local TCP port for the Caddy admin endpoint (1-65535, default 2019). Must differ from Port.

.EXAMPLE
    New-CaddyReverseProxyConfig -Upstream localhost:8080 -Port 8081 | ConvertTo-Json -Depth 10

.EXAMPLE
    New-CaddyReverseProxyConfig -Upstream 127.0.0.1:3000 -Port 8081 -AdminPort 2020

.OUTPUTS
    System.Collections.IDictionary
    A hashtable representing the Caddy JSON configuration.

.NOTES
    Local-only demo recipe: no TLS, certificate trust, or autosave changes. Custom and native
    Caddy configurations are supported via the core PSCaddy module.

.LINK
    https://caddyserver.com/docs/json/apps/http/
#>
function New-CaddyReverseProxyConfig {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Upstream,

        [Parameter(Mandatory)]
        [ValidateRange(1, 65535)]
        [int]$Port,

        [ValidateRange(1, 65535)]
        [int]$AdminPort = 2019
    )

    if ($Upstream -notmatch '^(?<host>.+):(?<port>\d+)$') {
        throw "Upstream must use 'host:port' format, for example 'localhost:8080' or '127.0.0.1:3000'."
    }
    $upstreamPort = [int]$Matches.port
    if ($upstreamPort -lt 1 -or $upstreamPort -gt 65535) {
        throw "Upstream port must be between 1 and 65535: $Upstream"
    }
    if ($AdminPort -eq $Port) {
        throw "AdminPort ($AdminPort) must differ from Port ($Port)."
    }

    [ordered]@{
        admin = [ordered]@{
            listen = "127.0.0.1:${AdminPort}"
            config = [ordered]@{
                persist = $false
            }
        }
        apps  = [ordered]@{
            http = [ordered]@{
                servers = [ordered]@{
                    local = [ordered]@{
                        listen = @("127.0.0.1:${Port}")
                        routes = @(
                            [ordered]@{
                                handle = @(
                                    [ordered]@{
                                        handler   = 'reverse_proxy'
                                        upstreams = @(
                                            [ordered]@{ dial = $Upstream }
                                        )
                                    }
                                )
                            }
                        )
                    }
                }
            }
        }
    }
}
