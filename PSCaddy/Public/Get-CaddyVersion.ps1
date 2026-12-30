<#
.SYNOPSIS
    Gets the version of the Caddy web server.

.DESCRIPTION
    Invokes `caddy version` and returns a PowerShell object with parsed
    version components. Follows https://caddyserver.com/docs/command-line#version

.EXAMPLE
    Get-CaddyVersion

    Returns a PSCustomObject with Version, Major, Minor, Patch, and Raw fields.

.EXAMPLE
    Get-CaddyVersion -CaddyPath "C:\tools\caddy.exe"

    Uses an explicit path to caddy.exe.
#>
function Get-CaddyVersion {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    $raw = Invoke-CaddyNative -ArgumentList @('version') -CaddyPath $CaddyPath
    $raw = $raw.Trim()

    if ($raw -notmatch '^v?(\d+)\.(\d+)\.(\d+)') {
        throw "Unexpected output from 'caddy version': $raw"
    }

    [PSCustomObject]@{
        Version = [version]::new($Matches[1], $Matches[2], $Matches[3])
        Major   = [int] $Matches[1]
        Minor   = [int] $Matches[2]
        Patch   = [int] $Matches[3]
        Raw     = $raw
    }
}
