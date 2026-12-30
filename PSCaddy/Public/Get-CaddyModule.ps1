<#
.SYNOPSIS
    Lists the modules compiled into the Caddy binary.

.DESCRIPTION
    Invokes `caddy list-modules` and returns structured module metadata.
    Follows https://caddyserver.com/docs/command-line#list-modules

.EXAMPLE
    Get-CaddyModule

.EXAMPLE
    Get-CaddyModule -CaddyPath "C:\tools\caddy.exe"
#>
function Get-CaddyModule {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    $raw = Invoke-CaddyNative -ArgumentList @('list-modules','--json') -CaddyPath $CaddyPath
    $raw | ConvertFrom-Json
}

