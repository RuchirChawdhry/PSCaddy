<#
.SYNOPSIS
    Gets the status of a Caddy server instance via the admin API.

.DESCRIPTION
    Queries the Caddy admin API to determine if an instance is running and
    retrieves its current configuration. Returns status information including
    the admin address and config availability.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 5.

.OUTPUTS
    System.Management.Automation.PSObject - Status object with Running, AdminAddress, and Config fields.

.EXAMPLE
    Get-CaddyStatus

.EXAMPLE
    $status = Get-CaddyStatus -AdminAddress '127.0.0.1:2019' -TimeoutSec 10
#>
function Get-CaddyStatus {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress = '127.0.0.1:2019',

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 300)]
        [int]$TimeoutSec = 5
    )

    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    try {
        $config = Invoke-PSCaddyAdminRequest `
            -AdminAddress $AdminAddress `
            -Method 'GET' `
            -Path '/config/' `
            -TimeoutSec $TimeoutSec

        return [PSCustomObject]@{
            Running      = $true
            AdminAddress = $AdminAddress
            Config       = $config
        }
    }
    catch {
        return [PSCustomObject]@{
            Running      = $false
            AdminAddress = $AdminAddress
            Config       = $null
            Error        = $_.Exception.Message
        }
    }
}
