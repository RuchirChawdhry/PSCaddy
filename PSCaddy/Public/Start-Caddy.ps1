<#
.SYNOPSIS
    Starts a Caddy server instance with an explicit configuration.

.DESCRIPTION
    Starts caddy.exe in the background using the official 'caddy start' command.
    Requires an explicit configuration file (Caddyfile or JSON). Does not
    automatically resume previous configurations or start without config.
    The admin address is determined by the config file; it must match the
    requested -AdminAddress. Refuses to start if an endpoint is already
    active at that address. Supports ShouldProcess for state-changing operations.

.PARAMETER ConfigPath
    Path to the Caddyfile or JSON configuration file. Required.

.PARAMETER CaddyPath
    Optional explicit path to caddy.exe. If not provided, searches PATH.

.PARAMETER AdminAddress
    Expected admin API address in host:port format. Default is '127.0.0.1:2019'.
    Must match the address defined in the config file. Only loopback
    addresses are allowed.

.PARAMETER TimeoutSec
    Timeout in seconds for admin API operations. Default is 30.

.EXAMPLE
    Start-Caddy -ConfigPath 'C:\apps\Caddyfile'

.EXAMPLE
    Start-Caddy -ConfigPath 'C:\apps\caddy.json' -CaddyPath 'C:\tools\caddy.exe'
#>
function Start-Caddy {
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

    # Extract admin address from config and verify it matches the requested address
    $configAdminAddress = Get-PSCaddyConfigAdminAddress -ConfigPath $configFullPath

    # Normalize localhost and 127.0.0.1 for comparison
    $normalize = {
        param([string]$addr)
        $addr -replace '^localhost:', '127.0.0.1:' -replace '^::1:', '127.0.0.1:'
    }
    $requested = & $normalize $AdminAddress
    $fromConfig = & $normalize $configAdminAddress

    if ($requested -ne $fromConfig) {
        throw "Config admin address '$configAdminAddress' does not match requested AdminAddress '$AdminAddress'. Update the config file or the -AdminAddress parameter."
    }

    # Refuse to start if an endpoint is already active at this address
    if (Test-PSCaddyAdminEndpointActive -AdminAddress $AdminAddress -TimeoutSec 3) {
        throw "A Caddy instance is already running at '$AdminAddress'. Refusing to start a duplicate. Stop the existing instance first."
    }

    if ($PSCmdlet.ShouldProcess("Caddy ($AdminAddress)", "Start with config '$configFullPath'")) {
        try {
            $ext = [System.IO.Path]::GetExtension($configFullPath).ToLower()
            if ($ext -eq '.json') {
                # JSON is native to Caddy; omit --adapter entirely
                $startArgs = @('start', '--config', $configFullPath)
            }
            else {
                $startArgs = @('start', '--config', $configFullPath, '--adapter', 'caddyfile')
            }
            $output = & $exe @startArgs 2>&1

            if ($LASTEXITCODE -ne 0) {
                throw "caddy start failed with exit code ${LASTEXITCODE}: $output"
            }

            Write-Verbose "Caddy started successfully using $exe"
            return [PSCustomObject]@{
                Status       = 'Started'
                CaddyPath    = $exe
                ConfigPath   = $configFullPath
                AdminAddress = $AdminAddress
            }
        }
        catch {
            throw "Failed to start Caddy: $($_.Exception.Message)"
        }
    }
}
