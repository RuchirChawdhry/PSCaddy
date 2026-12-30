<#
.SYNOPSIS
    Reloads the configuration of a running Caddy instance without stopping it.

.DESCRIPTION
    Reloads caddy.exe configuration using the official 'caddy reload' command.
    Applies a new configuration to a running Caddy instance without downtime.
    Supports ShouldProcess for state-changing operations.

.PARAMETER ConfigPath
    Path to the Caddyfile or JSON configuration file. Required.

.PARAMETER CaddyPath
    Optional explicit path to caddy.exe. If not provided, searches PATH.

.PARAMETER AdminAddress
    Admin API address in host:port format. Default is '127.0.0.1:2019'.
    Only loopback addresses are allowed.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30.

.EXAMPLE
    Update-CaddyConfig -ConfigPath 'C:\apps\Caddyfile'

.EXAMPLE
    Update-CaddyConfig -ConfigPath 'C:\apps\caddy.json' -AdminAddress '127.0.0.1:2019'
#>
function Update-CaddyConfig {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ConfigPath,

        [Parameter(Mandatory = $false)]
        [string]$CaddyPath,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAddress = '127.0.0.1:2019',

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 300)]
        [int]$TimeoutSec = 30
    )

    if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
        throw "ConfigPath '$ConfigPath' does not exist or is not a file."
    }

    $exe = Resolve-PSCaddyExePath -CaddyPath $CaddyPath
    Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress | Out-Null

    $configFullPath = (Resolve-Path -LiteralPath $ConfigPath).Path

    if ($PSCmdlet.ShouldProcess("Caddy ($AdminAddress)", "Reload with config '$configFullPath'")) {
        try {
            $ext = [System.IO.Path]::GetExtension($configFullPath).ToLower()
            if ($ext -eq '.json') {
                # JSON is native to Caddy; omit --adapter entirely
                $reloadArgs = @('reload', '--config', $configFullPath, '--address', $AdminAddress)
            }
            else {
                $reloadArgs = @('reload', '--config', $configFullPath, '--adapter', 'caddyfile', '--address', $AdminAddress)
            }
            $output = & $exe @reloadArgs 2>&1

            if ($LASTEXITCODE -ne 0) {
                throw "caddy reload failed with exit code ${LASTEXITCODE}: $output"
            }

            Write-Verbose 'Caddy reloaded successfully'
            return [PSCustomObject]@{
                Status       = 'Reloaded'
                ConfigPath   = $configFullPath
                AdminAddress = $AdminAddress
            }
        }
        catch {
            throw "Failed to reload Caddy: $($_.Exception.Message)"
        }
    }
}

