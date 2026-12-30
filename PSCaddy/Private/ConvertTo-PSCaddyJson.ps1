<#
.SYNOPSIS
    Serializes a PowerShell object to JSON with depth 100.

.DESCRIPTION
    Internal helper for the PSCaddy module. Converts typed PowerShell objects
    to JSON strings suitable for the Caddy admin API. Uses a maximum serialization
    depth of 100 as required by Caddy config structures.

.PARAMETER InputObject
    The PowerShell object to serialize.

.OUTPUTS
    System.String - JSON string representation.

.EXAMPLE
    $json = ConvertTo-PSCaddyJson -InputObject $configObject
#>
function ConvertTo-PSCaddyJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object]$InputObject
    )

    begin {
        $sb = [System.Text.StringBuilder]::new()
    }

    process {
        $json = $InputObject | ConvertTo-Json -Depth 100 -Compress
        [void]$sb.Append($json)
    }

    end {
        return $sb.ToString()
    }
}
