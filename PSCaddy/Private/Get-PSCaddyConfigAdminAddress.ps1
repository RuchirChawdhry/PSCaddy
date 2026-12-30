<#
.SYNOPSIS
    Extracts the admin listen address from a Caddy config file.

.DESCRIPTION
    Internal helper for the PSCaddy module. Parses a Caddyfile or JSON config
    to determine the admin API listen address. For JSON, reads the 'admin.listen'
    property. For Caddyfile, reads the 'admin' directive. Returns the Caddy
    default 'localhost:2019' when not explicitly configured.

.PARAMETER ConfigPath
    Path to the Caddyfile or JSON configuration file.

.OUTPUTS
    System.String - Admin address in host:port format.

.EXAMPLE
    $addr = Get-PSCaddyConfigAdminAddress -ConfigPath 'C:\apps\Caddyfile'
#>
function Get-PSCaddyConfigAdminAddress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ConfigPath
    )

    $ext = [System.IO.Path]::GetExtension($ConfigPath).ToLower()
    $defaultAddress = 'localhost:2019'

    if ($ext -eq '.json') {
        $content = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
        if ($content.admin -and $content.admin.listen) {
            return $content.admin.listen
        }
        return $defaultAddress
    }
    else {
        # Caddyfile: look for 'admin <address>' directive
        $lines = Get-Content -LiteralPath $ConfigPath
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed -match '^admin\s+(\S+)') {
                return $Matches[1]
            }
            # Also handle 'admin off' which disables the admin API
            if ($trimmed -match '^admin\s+off') {
                throw 'Caddyfile has admin API disabled (admin off). Cannot determine admin address.'
            }
        }
        return $defaultAddress
    }
}
