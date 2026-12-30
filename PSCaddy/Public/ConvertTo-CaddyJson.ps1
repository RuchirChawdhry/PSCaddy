<#
.SYNOPSIS
    Adapts a Caddyfile to JSON.

.DESCRIPTION
    Invokes `caddy adapt --config <path> --pretty` and returns the adapted
    configuration as a parsed PowerShell object (from JSON).
    Follows https://caddyserver.com/docs/command-line#adapt

.EXAMPLE
    ConvertTo-CaddyJson -Path "C:\Apps\My Site\Caddyfile"

.EXAMPLE
    $json = ConvertTo-CaddyJson -Path "./Caddyfile" -CaddyPath "C:\tools\caddy.exe"
#>
function ConvertTo-CaddyJson {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        # Path to the Caddyfile or JSON config to adapt.
        [Parameter(Mandatory, Position = 0)]
        [string] $Path,

        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Config file not found: $Path"
    }

    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $raw = Invoke-CaddyNative -ArgumentList @('adapt', '--config', $resolved, '--pretty') -CaddyPath $CaddyPath

    try {
        $raw | ConvertFrom-Json
    }
    catch {
        throw "Failed to parse 'caddy adapt' output as JSON: $($_.Exception.Message)"
    }
}
