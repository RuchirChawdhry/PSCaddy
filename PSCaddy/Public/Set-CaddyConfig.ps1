<#
.SYNOPSIS
    Sets or replaces the configuration of a running Caddy instance.

.DESCRIPTION
    Updates the active configuration via the Caddy admin API. Uses POST /load
    to replace the entire configuration, or POST/PUT/PATCH /config/[path] for
    granular updates. Accepts typed PowerShell objects and serializes them
    to JSON with depth 100. Supports ShouldProcess for state-changing operations.

.PARAMETER Config
    The configuration object to set. Can be a hashtable, PSCustomObject, or
    any serializable PowerShell object.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed.

.PARAMETER Path
    Optional config path for granular updates (e.g., 'apps/http').
    If not specified, replaces the entire configuration via /load.

.PARAMETER Method
    HTTP method for the request. Default is POST for /load, or POST for /config/.
    Options: POST, PUT, PATCH.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30.

.EXAMPLE
    $config = @{ apps = @{ http = @{ servers = @{} } } }
    Set-CaddyConfig -Config $config

.EXAMPLE
    Set-CaddyConfig -Config $httpConfig -Path 'apps/http' -Method 'PUT'
#>
function Set-CaddyConfig {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object]$Config,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress = '127.0.0.1:2019',

        [Parameter(Mandatory = $false)]
        [string]$Path,

        [Parameter(Mandatory = $false)]
        [ValidateSet('POST', 'PUT', 'PATCH')]
        [string]$Method = 'POST',

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 300)]
        [int]$TimeoutSec = 30
    )

    process {
    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    $apiPath = if ($Path) {
        if ($Path.StartsWith('/')) { $Path } else { "/config/$Path" }
    }
    else {
        '/load'
    }

    $target = if ($Path) { "Caddy config at '$Path'" } else { 'Caddy entire config' }

    if ($PSCmdlet.ShouldProcess("Caddy ($AdminAddress)", "Set $target")) {
        try {
            $jsonBody = ConvertTo-PSCaddyJson -InputObject $Config

            $result = Invoke-PSCaddyAdminRequest `
                -AdminAddress $AdminAddress `
                -Method $Method `
                -Path $apiPath `
                -Body $jsonBody `
                -TimeoutSec $TimeoutSec

            Write-Verbose 'Caddy config updated successfully'
            return [PSCustomObject]@{
                Status       = 'ConfigSet'
                AdminAddress = $AdminAddress
                Path         = $apiPath
                Result       = $result
            }
        }
        catch {
            throw "Failed to set Caddy config: $($_.Exception.Message)"
        }
    }
    }
}


