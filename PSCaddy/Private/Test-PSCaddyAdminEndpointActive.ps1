<#
.SYNOPSIS
    Checks whether a Caddy admin API endpoint is currently active.

.DESCRIPTION
    Internal helper for the PSCaddy module. Sends a lightweight GET request
    to the admin API /config/ endpoint to determine if a Caddy instance is
    currently running at the specified address. Returns $true if responsive,
    $false otherwise.

.PARAMETER AdminAddress
    Admin address in host:port format (e.g., '127.0.0.1:2019').

.PARAMETER TimeoutSec
    Timeout in seconds. Default is 3.

.OUTPUTS
    System.Boolean - $true if the endpoint responds, $false otherwise.

.EXAMPLE
    $active = Test-PSCaddyAdminEndpointActive -AdminAddress '127.0.0.1:2019'
#>
function Test-PSCaddyAdminEndpointActive {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 30)]
        [int]$TimeoutSec = 3
    )

    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null
    $baseUri = Get-PSCaddyAdminBaseUri -AdminAddress $AdminAddress

    try {
        $null = Invoke-RestMethod `
            -Uri "$baseUri/config/" `
            -Method GET -NoProxy -MaximumRedirection 0 `
            -TimeoutSec $TimeoutSec `
            -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

