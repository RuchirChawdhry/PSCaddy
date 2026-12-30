#requires -Version 7.0

<#
.SYNOPSIS
    PSCaddy module root.

.DESCRIPTION
    Dot-sources all Private/*.ps1 and Public/*.ps1 scripts in deterministic
    (ordinal, case-insensitive) name order. Private scripts load first so
    public functions can rely on them. Export lists are declared explicitly
    in PSCaddy.psd1 (FunctionsToExport); this script does not use Export-ModuleMember
    so that integration can add explicit exports later without editing this file.
#>

$moduleRoot = $PSScriptRoot
$PSCaddyInstalledPath = $null

# Dot-source private helpers first, in deterministic name order.
$privateScripts = Get-ChildItem -Path (Join-Path $moduleRoot 'Private') -Filter *.ps1 -Recurse -File |
    Sort-Object { $_.FullName.ToUpperInvariant() }
foreach ($script in $privateScripts) {
    . $script.FullName
}

# Dot-source public functions second, in deterministic name order.
$publicScripts = Get-ChildItem -Path (Join-Path $moduleRoot 'Public') -Filter *.ps1 -File |
    Sort-Object { $_.FullName.ToUpperInvariant() }
foreach ($script in $publicScripts) {
    . $script.FullName
}

Set-Alias -Name Reload-Caddy -Value Update-CaddyConfig -Scope Script

