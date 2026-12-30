<#
.SYNOPSIS
    Validates that an admin address is restricted to loopback.

.DESCRIPTION
    Internal helper for the PSCaddy module. Ensures the Caddy admin API address
    is only reachable via loopback (127.0.0.1, ::1, or localhost) for security.
    Throws a terminating error if a non-loopback address is provided.

.PARAMETER AdminAddress
    The admin address in host:port format (e.g., '127.0.0.1:2019').

.EXAMPLE
    Test-PSCaddyAdminLoopback -AdminAddress '127.0.0.1:2019'
#>
function Test-PSCaddyAdminLoopback {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$AdminAddress
    )

    $hostPart = ($AdminAddress -split ':')[0]

    $loopbackHosts = @('127.0.0.1', '::1', 'localhost', '::ffff:127.0.0.1')

    if ($loopbackHosts -notcontains $hostPart.ToLower()) {
        throw "AdminAddress '$AdminAddress' is not a loopback address. Only loopback (127.0.0.1, ::1, localhost) is allowed for security."
    }

    return $true
}
