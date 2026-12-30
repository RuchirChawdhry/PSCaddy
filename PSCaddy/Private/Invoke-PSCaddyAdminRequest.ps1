<#
.SYNOPSIS
    Sends an HTTP request to the Caddy admin API with strict error handling.

.DESCRIPTION
    Internal helper for the PSCaddy module. Performs Invoke-RestMethod against
    the Caddy admin API with a configurable timeout. Validates loopback
    restriction on the admin address. Throws terminating errors on failure.

.PARAMETER AdminAddress
    The admin address in host:port format (e.g., '127.0.0.1:2019').

.PARAMETER Method
    HTTP method (GET, POST, PUT, PATCH, DELETE). Default is GET.

.PARAMETER Path
    API path appended to the base URI (e.g., '/config/' or '/load').

.PARAMETER Body
    Optional request body. Serialized to JSON if it is not a string.

.PARAMETER ContentType
    Content type header. Default is 'application/json'.

.PARAMETER TimeoutSec
    Timeout in seconds. Default is 30.

.OUTPUTS
    System.Object - Deserialized JSON response from the API.

.EXAMPLE
    $config = Invoke-PSCaddyAdminRequest -AdminAddress '127.0.0.1:2019' -Path '/config/'
#>
function Invoke-PSCaddyAdminRequest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$AdminAddress,

        [Parameter(Mandatory = $false)]
        [ValidateSet('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $false)]
        [object]$Body,

        [Parameter(Mandatory = $false)]
        [string]$ContentType = 'application/json',

        [Parameter(Mandatory = $false)]
        [int]$TimeoutSec = 30
    )

    $baseUri = Get-PSCaddyAdminBaseUri -AdminAddress $AdminAddress
    $uri = "$baseUri$Path"

    $params = @{
        Uri         = $uri
        Method      = $Method
        TimeoutSec  = $TimeoutSec
        ContentType = $ContentType
        ErrorAction = 'Stop'
        NoProxy = $true
        MaximumRedirection = 0
    }

    if ($Body -and $Method -ne 'GET' -and $Method -ne 'DELETE') {
        if ($Body -is [string]) {
            $params.Body = $Body
        }
        else {
            $params.Body = ConvertTo-PSCaddyJson -InputObject $Body
        }
    }

    try {
        $response = Invoke-RestMethod @params
        return $response
    }
    catch {
        throw "Caddy admin API request failed: $($_.Exception.Message)"
    }
}

