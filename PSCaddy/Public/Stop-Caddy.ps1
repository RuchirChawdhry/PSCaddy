<#
.SYNOPSIS
    Stops a running Caddy server instance gracefully.

.DESCRIPTION
    Stops caddy.exe using the official 'caddy stop' command which gracefully
    shuts down the running instance via the admin API. Supports ShouldProcess
    for state-changing operations.

.PARAMETER CaddyPath
    Optional explicit path to caddy.exe. If not provided, searches PATH.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30.

.EXAMPLE
    Stop-Caddy

.EXAMPLE
    Stop-Caddy -CaddyPath 'C:\tools\caddy.exe' -AdminAddress '127.0.0.1:2019'
#>
function Stop-Caddy {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $false)]
        [string]$CaddyPath,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress = '127.0.0.1:2019',

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 300)]
        [int]$TimeoutSec = 30
    )

    $exe = Resolve-PSCaddyExePath -CaddyPath $CaddyPath
    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    if ($PSCmdlet.ShouldProcess("Caddy ($AdminAddress)", 'Stop')) {
        try {
            $stopArgs = @('stop', '--address', $AdminAddress)
            $output = & $exe @stopArgs 2>&1

            if ($LASTEXITCODE -ne 0) {
                throw "caddy stop failed with exit code ${LASTEXITCODE}: $output"
            }

            Write-Verbose 'Caddy stopped successfully'
            return [PSCustomObject]@{
                Status       = 'Stopped'
                AdminAddress = $AdminAddress
            }
        }
        catch {
            throw "Failed to stop Caddy: $($_.Exception.Message)"
        }
    }
}
