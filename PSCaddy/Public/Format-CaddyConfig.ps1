<#
.SYNOPSIS
    Formats a Caddyfile.

.DESCRIPTION
    Invokes `caddy fmt` to normalize Caddyfile formatting.
    Follows https://caddyserver.com/docs/command-line#fmt

    By default, returns the formatted content as a string without modifying
    any files. Use -Write to overwrite the file in place; this is the only
    write operation in the module and it supports ShouldProcess.

.EXAMPLE
    Format-CaddyConfig -Path "C:\Apps\My Site\Caddyfile"

    Returns the formatted Caddyfile content as a string.

.EXAMPLE
    Format-CaddyConfig -Path "C:\Apps\My Site\Caddyfile" -Write

    Overwrites the file with formatted content (supports -WhatIf / -Confirm).
#>
function Format-CaddyConfig {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([string])]
    param(
        # Path to the Caddyfile to format.
        [Parameter(Mandatory, Position = 0)]
        [string] $Path,

        # Overwrite the file in place instead of returning the formatted string.
        [switch] $Write,

        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Config file not found: $Path"
    }

    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)

    if ($Write) {
        if ($PSCmdlet.ShouldProcess($resolved, 'Overwrite with formatted Caddyfile')) {
            Invoke-CaddyNative -ArgumentList @('fmt', '--overwrite', $resolved) -CaddyPath $CaddyPath | Out-Null
        }
        return
    }

    Invoke-CaddyNative -ArgumentList @('fmt', $resolved) -CaddyPath $CaddyPath -AcceptFormatDifference
}

