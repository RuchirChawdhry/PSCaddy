function Get-PSCaddyConfigAdminAddress {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$ConfigPath,[string]$CaddyPath)
    $config = if ([IO.Path]::GetExtension($ConfigPath) -eq '.json') {
        Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json -AsHashtable
    } else {
        ConvertTo-CaddyJson -Path $ConfigPath -CaddyPath $CaddyPath
    }
    if ($config.admin.disabled) { throw 'The configuration disables the Caddy admin API.' }
    if ($config.admin.listen) { return [string]$config.admin.listen }
    return 'localhost:2019'
}
