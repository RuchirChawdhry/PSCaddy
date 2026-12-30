<#
.SYNOPSIS
    Lists the modules compiled into the Caddy binary.

.DESCRIPTION
    Invokes `caddy list-modules` and returns the module names as a string array.
    Follows https://caddyserver.com/docs/command-line#list-modules

.EXAMPLE
    Get-CaddyModule

.EXAMPLE
    Get-CaddyModule -CaddyPath "C:\tools\caddy.exe"
#>
function Get-CaddyModule {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    $raw = Invoke-CaddyNative -ArgumentList @('list-modules') -CaddyPath $CaddyPath
    $raw -split '\r?\n' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_.Trim() }
}
