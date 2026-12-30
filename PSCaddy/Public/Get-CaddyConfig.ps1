<#
.SYNOPSIS
    Gets a Caddy configuration from a file or a running Caddy instance.

.DESCRIPTION
    With -Path, reads a Caddyfile or JSON configuration file and returns the
    parsed configuration as a PSCustomObject. Caddyfiles are adapted via the
    official `caddy adapt --adapter caddyfile`; JSON files are parsed directly
    without requiring Caddy.

    Without -Path, retrieves the active configuration from the Caddy admin API
    using the GET /config/ endpoint. Returns the full JSON configuration object.

.PARAMETER Path
    Path to a Caddyfile or JSON configuration file. When specified, reads the
    file directly instead of querying the live admin API.

.PARAMETER CaddyPath
    Explicit path to caddy.exe. Only used when adapting a Caddyfile (File
    parameter set). If omitted, resolved from PATH.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed. (Live parameter set)

.PARAMETER ApiPath
    Optional config path to retrieve a sub-object from the live instance
    (e.g., 'apps/http'). If not specified, returns the entire configuration.
    (Live parameter set)

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30. (Live parameter set)

.OUTPUTS
    System.Object - Deserialized JSON configuration object.

.EXAMPLE
    $config = Get-CaddyConfig

.EXAMPLE
    $httpConfig = Get-CaddyConfig -ApiPath 'apps/http'

.EXAMPLE
    $fileConfig = Get-CaddyConfig -Path "C:\Apps\My Site\Caddyfile"

.EXAMPLE
    $jsonConfig = Get-CaddyConfig -Path "./caddy.json"
#>
function Get-CaddyConfig {
    [CmdletBinding(DefaultParameterSetName = 'Live')]
    [OutputType([PSCustomObject])]
    param(
        # Path to a Caddyfile or JSON configuration file.
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'File')]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        # Explicit path to caddy.exe. Only used for Caddyfile adaptation.
        [Parameter(Mandatory = $false, ParameterSetName = 'File')]
        [string] $CaddyPath,

        # Admin API address in host:port format.
        [Parameter(Mandatory = $false, ParameterSetName = 'Live')]
        [ValidateNotNullOrEmpty()]
        [string] $AdminAddress = '127.0.0.1:2019',

        # Optional config path to retrieve a sub-object from the live instance.
        [Parameter(Mandatory = $false, ParameterSetName = 'Live')]
        [string] $ApiPath = '/config/',

        # Timeout in seconds for admin API operations.
        [Parameter(Mandatory = $false, ParameterSetName = 'Live')]
        [ValidateRange(1, 300)]
        [int] $TimeoutSec = 30
    )

    if ($PSCmdlet.ParameterSetName -eq 'File') {
        return ConvertFrom-PSCaddyConfigFile -Path $Path -CaddyPath $CaddyPath
    }

    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    $apiPath = if ($ApiPath.StartsWith('/')) { $ApiPath } else { "/config/$ApiPath" }
    if (-not $apiPath.StartsWith('/config')) {
        $apiPath = "/config/$ApiPath"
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
