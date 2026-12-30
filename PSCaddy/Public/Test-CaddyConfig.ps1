<#
.SYNOPSIS
    Validates a Caddy configuration file.

.DESCRIPTION
    Invokes `caddy validate --config <path>` and returns $true when the
    configuration is valid. Throws a terminating error (with caddy's stderr)
    when validation fails or caddy exits nonzero.
    Follows https://caddyserver.com/docs/command-line#validate

.EXAMPLE
    Test-CaddyConfig -Path "C:\Apps\My Site\Caddyfile"

.EXAMPLE
    Test-CaddyConfig -Path "C:\Apps\My Site\Caddyfile" -CaddyPath "C:\tools\caddy.exe"
#>
function Test-CaddyConfig {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        # Path to the Caddyfile or JSON config to validate.
        [Parameter(Mandatory, Position = 0)]
        [string] $Path,

        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Config file not found: $Path"
    }

    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    Invoke-CaddyNative -ArgumentList @('validate', '--config', $resolved) -CaddyPath $CaddyPath | Out-Null
    return $true
}
