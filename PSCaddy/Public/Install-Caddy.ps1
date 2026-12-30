<#
.SYNOPSIS
    Installs, or reuses, the official Caddy Windows executable.
.DESCRIPTION
    Reuses an existing Caddy executable when suitable; otherwise downloads the
    matching stable official Windows binary, verifies its SHA-256 archive digest,
    checks the executable version and installs it for the current user.
    No administrator privileges or PATH changes are required.
.PARAMETER Version
    Optional exact stable Caddy version, such as 2.11.9. If omitted, reuse an
    existing installation or obtain the latest stable version.
.PARAMETER InstallDirectory
    Optional destination folder. Defaults to LocalAppData/PSCaddy/bin. An
    explicitly supplied folder is selected for this module session; supply
    -CaddyPath in future sessions for installations outside the default path.
.PARAMETER Force
    Replace the executable in the selected installation directory after verification.
    Does not overwrite an executable elsewhere on PATH; only the chosen destination.
.EXAMPLE
    Install-Caddy
.EXAMPLE
    Install-Caddy -Version 2.11.9
.EXAMPLE
    Install-Caddy -InstallDirectory C:\Tools\Caddy -WhatIf
#>
function Install-Caddy {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject])]
    param(
        [ValidatePattern('^\d+\.\d+\.\d+$')]
        [string]$Version,
        [ValidateNotNullOrEmpty()]
        [string]$InstallDirectory,
        [switch]$Force
    )
    $arch = Get-PSCaddyWindowsArchitecture
    $explicitDirectory = $PSBoundParameters.ContainsKey('InstallDirectory')
    if (-not $explicitDirectory) { $InstallDirectory = Get-PSCaddyManagedDirectory }
    $directory = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDirectory)
    $target = Join-Path $directory 'caddy.exe'

    $existing = if ($explicitDirectory) {
        if (Test-Path -LiteralPath $target -PathType Leaf) { $target }
    } else { Find-PSCaddyExePath }

    if ($existing -and -not $Force) {
        $info = Get-CaddyVersion -CaddyPath $existing
        if (-not $Version -or $info.Version.ToString() -eq $Version) {
            if ($explicitDirectory -and -not $WhatIfPreference) { $script:PSCaddyInstalledPath = $existing }
            return [pscustomobject]@{ Status='AlreadyInstalled'; Version=$info.Version; Path=$existing; Architecture=$arch }
        }
    }
    if ((Test-Path -LiteralPath $target -PathType Leaf) -and -not $Force) {
        throw "An executable already exists at $target. Use -Force to replace this managed installation."
    }
    if (-not $PSCmdlet.ShouldProcess($target, 'Download and install verified official Caddy')) { return }

    $release = Get-PSCaddyOfficialRelease -Version $Version
    $path = Save-PSCaddyOfficialBinary -Release $release -Directory $directory
    $script:PSCaddyInstalledPath = $path
    [pscustomobject]@{ Status='Installed'; Version=[version]$release.Version; Path=$path; Architecture=$arch; SHA256=$release.SHA256 }
}
