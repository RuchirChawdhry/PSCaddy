<#
.SYNOPSIS
    Resolves the path to caddy.exe from an explicit path or the system PATH.

.DESCRIPTION
    Internal helper for the PSCaddy module. Resolves the caddy.exe binary path
    using the provided -CaddyPath if given, otherwise searches the system PATH.
    Throws a terminating error if caddy.exe cannot be found.

.PARAMETER CaddyPath
    Optional explicit path to caddy.exe. If not provided, searches PATH.

.OUTPUTS
    System.String - Full path to caddy.exe.

.EXAMPLE
    $exe = Resolve-PSCaddyExePath -CaddyPath 'C:\tools\caddy.exe'
#>
function Resolve-PSCaddyExePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$CaddyPath
    )

    if ($CaddyPath) {
        if (Test-Path -LiteralPath $CaddyPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $CaddyPath).Path
        }
        throw "Specified CaddyPath '$CaddyPath' does not exist or is not a file."
    }

    $caddy = Get-Command -Name 'caddy.exe' -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty Source

    if (-not $caddy) {
        $caddy = Get-Command -Name 'caddy' -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty Source
    }

    if (-not $caddy) {
        throw 'caddy.exe not found on PATH. Specify -CaddyPath explicitly.'
    }

    return $caddy
}
