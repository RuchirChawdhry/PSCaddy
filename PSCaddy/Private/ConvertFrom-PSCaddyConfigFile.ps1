<#
.SYNOPSIS
    Reads a Caddy configuration file into a PowerShell object.

.DESCRIPTION
    Internal helper for the PSCaddy module. If the path ends in .json, reads the
    file directly with ConvertFrom-Json (no Caddy required). Otherwise, treats the
    file as a Caddyfile and invokes `caddy adapt --adapter caddyfile --config <path>
    --pretty`, then parses the JSON output.

    This function is private to the module and is not exported.

.PARAMETER Path
    Path to the Caddyfile or JSON configuration file.

.PARAMETER CaddyPath
    Explicit path to caddy.exe. Only used for Caddyfile adaptation. If omitted,
    resolved from PATH.

.OUTPUTS
    System.Object - Deserialized JSON configuration object.
#>
function ConvertFrom-PSCaddyConfigFile {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        # Path to the Caddyfile or JSON config to read.
        [Parameter(Mandatory, Position = 0)]
        [string] $Path,

        # Explicit path to caddy.exe. Only used for Caddyfile adaptation.
        [string] $CaddyPath
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Config file not found: $Path"
    }

    $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)

    if ($resolved -like '*.json') {
        # Native JSON file: no Caddy necessary.
        try {
            return Get-Content -LiteralPath $resolved -Raw | ConvertFrom-Json
        }
        catch {
            throw "Failed to parse JSON config file '$resolved': $($_.Exception.Message)"
        }
    }

    # Caddyfile: adapt via the official CLI.
    try {
        $raw = Invoke-CaddyNative -ArgumentList @('adapt', '--adapter', 'caddyfile', '--config', $resolved, '--pretty') -CaddyPath $CaddyPath
        return $raw | ConvertFrom-Json
    }
    catch {
        throw "Failed to adapt Caddyfile '$resolved': $($_.Exception.Message)"
    }
}
