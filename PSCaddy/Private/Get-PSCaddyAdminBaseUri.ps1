<#
.SYNOPSIS
    Builds the base URI for the Caddy admin API.

.DESCRIPTION
    Internal helper for the PSCaddy module. Constructs an HTTP base URI from
    an admin address in host:port format. Validates loopback restriction.

.PARAMETER AdminAddress
    The admin address in host:port format (e.g., '127.0.0.1:2019').

.OUTPUTS
    System.String - Base URI like 'http://127.0.0.1:2019'.

.EXAMPLE
    $uri = Get-PSCaddyAdminBaseUri -AdminAddress '127.0.0.1:2019'
#>
function Get-PSCaddyAdminBaseUri {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$AdminAddress
    )

    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    return "http://$AdminAddress"
}
