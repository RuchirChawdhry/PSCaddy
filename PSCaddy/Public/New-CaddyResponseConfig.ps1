<#
.SYNOPSIS
    Creates a minimal local-only Caddy JSON config that returns a fixed response body over plain HTTP.

.DESCRIPTION
    New-CaddyResponseConfig builds a minimal, structured Caddy JSON configuration as a native
    PowerShell hashtable for the Caddy 'static_response' handler, following the standard Caddy JSON
    schema at https://caddyserver.com/docs/json/apps/http/.

    This is a local-only recipe:
    - The HTTP server binds to 127.0.0.1:<Port> only, using plain HTTP (no TLS).
    - The admin endpoint binds to 127.0.0.1:<AdminPort> (default 2019), and admin.config.persist
      is set to false so that loading this demo config does not alter Caddy's autosaved config.

    The returned object can be piped to ConvertTo-Json or Set-CaddyConfig. For custom or fully
    native Caddy configurations, use the core PSCaddy module directly.

.PARAMETER Body
    Response body returned to clients. May be an empty string.

.PARAMETER Port
    Local TCP port for the HTTP server (1-65535).

.PARAMETER AdminPort
    Local TCP port for the Caddy admin endpoint (1-65535, default 2019). Must differ from Port.

.EXAMPLE
    New-CaddyResponseConfig -Body 'Hello, world!' -Port 8080 | ConvertTo-Json -Depth 10

.EXAMPLE
    New-CaddyResponseConfig -Body '' -Port 8080 -AdminPort 2020

.OUTPUTS
    System.Collections.IDictionary
    A hashtable representing the Caddy JSON configuration.

.NOTES
    Local-only demo recipe: no TLS, certificate trust, or autosave changes. Custom and native
    Caddy configurations are supported via the core PSCaddy module.

.LINK
    https://caddyserver.com/docs/json/apps/http/
#>
function New-CaddyResponseConfig {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Body,

        [Parameter(Mandatory)]
        [ValidateRange(1, 65535)]
        [int]$Port,

        [ValidateRange(1, 65535)]
        [int]$AdminPort = 2019
    )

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
                                        handler = 'static_response'
                                        body    = $Body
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
