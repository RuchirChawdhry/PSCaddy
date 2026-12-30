@{
    # Script module or binary module file associated with this manifest.
    RootModule        = 'PSCaddy.psm1'

    # Version of this module.
    ModuleVersion     = '0.3.1'

    # ID used to uniquely identify this module
    GUID              = 'c96c1b8c-19e2-4afe-856c-7280e67273b3'

    # Author of this module
    Author            = 'Ruchir Chawdhry'

    # Company or vendor of this module
    CompanyName       = 'PSCaddy'

    # Copyright statement for this module
    Copyright         = '(c) 2026 Ruchir Chawdhry. MIT.'

    # Description of the functionality provided by this module
    Description       = 'PowerShell 7 module for Caddy 2 on Windows: server lifecycle, object-based configuration, file servers and reverse proxies.'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion = '7.0'
    CompatiblePSEditions = @('Core')

    # Functions to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    FunctionsToExport = @(
        'Install-Caddy'
        'Get-CaddyVersion'
        'Get-CaddyModule'
        'Test-CaddyConfig'
        'Format-CaddyConfig'
        'Start-Caddy'
        'Stop-Caddy'
        'Update-CaddyConfig'
        'Get-CaddyStatus'
        'Get-CaddyConfig'
        'Set-CaddyConfig'
        'New-CaddyFileServerConfig'
        'New-CaddyReverseProxyConfig'
        'New-CaddyResponseConfig'
    )

    # Cmdlets to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    CmdletsToExport   = @()

    # Variables to export from this module
    VariablesToExport = @()

    # Aliases to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    AliasesToExport   = @('Reload-Caddy')

    # Private data to pass to the module specified in RootModule/ModuleToProcess. This may also contain a PSData hashtable with additional module metadata used by PowerShell.
    PrivateData       = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags       = @('Caddy', 'WebServer', 'CLI', 'ReverseProxy')

            LicenseUri = 'https://github.com/RuchirChawdhry/PSCaddy/blob/main/LICENSE'

            ProjectUri = 'https://github.com/RuchirChawdhry/PSCaddy'

            # A URL to an icon representing this module.
            # IconUri = ''

            # ReleaseNotes of this module
            ReleaseNotes = 'v0.3.1: Install-Caddy -WithModule builds custom Caddy executables with xcaddy, preserving stock and bundled distributions.'
        }
    }
}





