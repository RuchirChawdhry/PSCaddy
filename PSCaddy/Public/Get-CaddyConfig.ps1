<#
.SYNOPSIS
    Gets the current configuration from a running Caddy instance.

.DESCRIPTION
    Retrieves the active configuration from the Caddy admin API using the
    GET /config/ endpoint. Returns the full JSON configuration object.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed.

.PARAMETER Path
    Optional config path to retrieve a sub-object (e.g., 'apps/http').
    If not specified, returns the entire configuration.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30.

.OUTPUTS
    System.Object - Deserialized JSON configuration object.

.EXAMPLE
    $config = Get-CaddyConfig

.EXAMPLE
    $httpConfig = Get-CaddyConfig -Path 'apps/http'
#>
function Get-CaddyConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress = '127.0.0.1:2019',

        [Parameter(Mandatory = $false)]
        [string]$Path = '/config/',

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 300)]
        [int]$TimeoutSec = 30
    )

    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    $apiPath = if ($Path.StartsWith('/')) { $Path } else { "/config/$Path" }
    if (-not $apiPath.StartsWith('/config')) {
        $apiPath = "/config/$Path"
    }

    try {
        $config = Invoke-PSCaddyAdminRequest `
            -AdminAddress $AdminAddress `
            -Method 'GET' `
            -Path $apiPath `
            -TimeoutSec $TimeoutSec

        return $config
    }
    catch {
        throw "Failed to get Caddy config: $($_.Exception.Message)"
    }
}
