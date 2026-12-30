function Get-PSCaddyManagedDirectory {
    Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PSCaddy/bin'
}

function Find-PSCaddyExePath {
    [CmdletBinding()]
    param()
    # A custom installation selected during this module session is preferred.
    foreach ($candidate in @($script:PSCaddyInstalledPath, (Join-Path $script:moduleRoot 'bin/caddy.exe'), (Join-Path (Get-PSCaddyManagedDirectory) 'caddy.exe'))) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).ProviderPath
        }
    }
    $command = Get-Command -Name caddy.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
}

function Resolve-PSCaddyExePath {
    [CmdletBinding()]
    param([string]$CaddyPath)
    if ($CaddyPath) {
        if (Test-Path -LiteralPath $CaddyPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $CaddyPath).ProviderPath
        }
        throw "Specified CaddyPath '$CaddyPath' does not exist or is not a file."
    }
    $exe = Find-PSCaddyExePath
    if (-not $exe) { throw 'Caddy executable not found. Run Install-Caddy or specify -CaddyPath.' }
    return $exe
}
