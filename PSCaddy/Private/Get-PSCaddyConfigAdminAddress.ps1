function Get-PSCaddyConfigAdminAddress {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$ConfigPath,[string]$CaddyPath)
    $config = ConvertFrom-PSCaddyConfigFile -Path $ConfigPath -CaddyPath $CaddyPath
    if ($config.admin.disabled) { throw 'The configuration disables the Caddy admin API.' }
    if ($config.admin.listen) { return [string]$config.admin.listen }
    return 'localhost:2019'
}
