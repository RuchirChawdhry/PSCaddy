@{
    # Script module or binary module file associated with this manifest.
    RootModule        = 'PSCaddy.psm1'

    # Version of this module.
    ModuleVersion     = '0.1.0'

    # ID used to uniquely identify this module
    GUID              = 'a1b2c3d4-0000-4000-8000-000000000001'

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
    )

    # Cmdlets to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    CmdletsToExport   = @()

    # Variables to export from this module
    VariablesToExport = @()

    # Aliases to export from this module, for best performance, do not use wildcards and do not delete the entry, use an explicit list if needed.
    AliasesToExport   = @()

    # Private data to pass to the module specified in RootModule/ModuleToProcess. This may also contain a PSData hashtable with additional module metadata used by PowerShell.
    PrivateData       = @{
        PSData = @{
            # Tags applied to this module. These help with module discovery in online galleries.
            Tags       = @('Caddy', 'WebServer', 'CLI', 'ReverseProxy')

            # A URL to the license for this module.
            LicenseUri = 'https://github.com/pscaddy/PSCaddy/blob/main/LICENSE'

            # A URL to the main website for this project.
            ProjectUri = 'https://github.com/pscaddy/PSCaddy'

            # A URL to an icon representing this module.
            # IconUri = ''

            # ReleaseNotes of this module
            ReleaseNotes = 'Initial module foundation: native CLI wrappers for caddy.exe.'
        }
    }
}
