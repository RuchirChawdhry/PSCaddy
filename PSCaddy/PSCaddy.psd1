@{
    # Script module or binary module file associated with this manifest.
    RootModule        = 'PSCaddy.psm1'

    # Version of this module.
    ModuleVersion     = '0.1.0'

    # ID used to uniquely identify this module
    GUID              = 'c96c1b8c-19e2-4afe-856c-7280e67273b3'

    # Author of this module
    Author            = 'PSCaddy'

    # Company or vendor of this module
    CompanyName       = 'PSCaddy'

    # Copyright statement for this module
    Copyright         = '(c) PSCaddy. All rights reserved.'

    # Description of the functionality provided by this module
    Description       = 'PowerShell wrapper for the official Caddy web server CLI (caddy.exe).'

    # Minimum version of the PowerShell engine required by this module
    PowerShellVersion = '7.0'

    # Functions to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    FunctionsToExport = @(
        'Get-CaddyVersion'
        'Get-CaddyModule'
        'Test-CaddyConfig'
        'ConvertTo-CaddyJson'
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

            # A URL to the license for this module.

            # A URL to the main website for this project.

            # A URL to an icon representing this module.
            # IconUri = ''

            # ReleaseNotes of this module
            ReleaseNotes = 'Initial module foundation: native CLI wrappers for caddy.exe.'
        }
    }
}


