<#
.SYNOPSIS
    Installs, or reuses, the official Caddy Windows executable.
.DESCRIPTION
    Reuses an existing Caddy executable when suitable; otherwise downloads the
    matching stable official Windows binary, verifies its SHA-256 archive digest,
    checks the executable version and installs it for the current user.
    No administrator privileges or PATH changes are required. With -WithModule, build a custom executable using xcaddy and the Go toolchain.
.PARAMETER Version
    Optional exact stable Caddy version, such as 2.11.9. If omitted, reuse an
    existing installation or obtain the latest stable version.
.PARAMETER InstallDirectory
    Optional destination folder. Defaults to LocalAppData/PSCaddy/bin for stock Caddy or a recipe-specific directory for custom builds. An
    explicitly supplied folder is selected for this module session; supply
    -CaddyPath in future sessions for installations outside the default path.
.PARAMETER WithModule
    Go module paths, optionally pinned with @version, to compile into a custom
    Caddy build using xcaddy. Requires Go on PATH. Only add plugins you trust.
    Custom builds use a separate directory and are selected for this session.
.PARAMETER XcaddyPath
    Optional explicit xcaddy executable. If none is on PATH, download and
    verify the official pinned xcaddy binary in the isolated build directory.
.PARAMETER Force
    Replace the executable in the selected installation directory after verification.
    Does not overwrite an executable elsewhere on PATH; only the chosen destination.
.EXAMPLE
    Install-Caddy
.EXAMPLE
    Install-Caddy -Version 2.11.9
.EXAMPLE
    Install-Caddy -Version 2.11.9 -WithModule github.com/caddy-dns/cloudflare@v0.2.4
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
        [string[]]$WithModule,
        [string]$XcaddyPath,
        [switch]$Force
    )
    $arch = Get-PSCaddyWindowsArchitecture
    $explicitDirectory = $PSBoundParameters.ContainsKey('InstallDirectory')
    if ($PSBoundParameters.ContainsKey('WithModule')) {
        $spec=Get-PSCaddyCustomBuildSpec -Version $Version -Modules $WithModule -Architecture $arch
        if(-not $explicitDirectory){
            $InstallDirectory=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) "PSCaddy/custom/$($spec.Id)"
        }
        $directory=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDirectory)
        $target=Join-Path $directory 'caddy.exe'
        if(-not $Force){
            $existing=Read-PSCaddyCustomBuild -Spec $spec -Directory $directory
            if($existing){
                if(-not $WhatIfPreference){$script:PSCaddyInstalledPath=$existing.Path}
                return $existing
            }
            if(Test-Path -LiteralPath $target -PathType Leaf){
                throw "An executable already exists at $target with a different or missing build record. Choose another directory or use -Force."
            }
        }
        if(-not $PSCmdlet.ShouldProcess($target, "Build custom Caddy with $($spec.Modules -join ', ')")){return}
        $result=Install-PSCaddyCustomBinary -Spec $spec -Directory $directory -XcaddyPath $XcaddyPath
        $script:PSCaddyInstalledPath=$result.Path
        return $result
    }
    if($XcaddyPath){throw '-XcaddyPath requires -WithModule.'}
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
