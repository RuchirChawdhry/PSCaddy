function Test-PSCaddyAdminLoopback {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$AdminAddress)
    if ($AdminAddress -notmatch '^(localhost|127\.0\.0\.1|\[::1\]):([0-9]{1,5})$' -or ([int]$Matches[2] -lt 1 -or [int]$Matches[2] -gt 65535)) {
        throw "AdminAddress '$AdminAddress' must be localhost, 127.0.0.1 or [::1] with a valid port."
    }
    return $true
}

