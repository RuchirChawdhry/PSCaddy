<#
.SYNOPSIS
    Internal helper to invoke the official caddy.exe CLI safely.

.DESCRIPTION
    Resolves the caddy.exe path (explicit -CaddyPath or PATH lookup), passes
    arguments via ProcessStartInfo.ArgumentList (no shell re-parsing, no
    Invoke-Expression, correct quoting for paths with spaces), and throws a
    terminating error with stderr details on nonzero exit code.

    This function is private to the module and is not exported.
#>
function Invoke-CaddyNative {
    [CmdletBinding()]
    param(
        # Arguments to pass to caddy.exe. Each element is passed as one
        # argument; .NET handles quoting, so paths with spaces are safe.
        [Parameter(Mandatory)]
        [string[]] $ArgumentList,

        # Explicit path to caddy.exe. If omitted, resolved from PATH.
        [string] $CaddyPath
    )

    $resolvedPath = $CaddyPath
    if ([string]::IsNullOrWhiteSpace($resolvedPath)) {
        $resolvedPath = (Get-Command -Name caddy.exe -CommandType Application -ErrorAction SilentlyContinue).Source
        if ([string]::IsNullOrWhiteSpace($resolvedPath)) {
            $resolvedPath = (Get-Command -Name caddy -CommandType Application -ErrorAction SilentlyContinue).Source
        }
        if ([string]::IsNullOrWhiteSpace($resolvedPath)) {
            throw 'Caddy CLI not found. Install caddy.exe and ensure it is on PATH, or pass -CaddyPath explicitly.'
        }
    }
    elseif (-not (Test-Path -LiteralPath $resolvedPath -PathType Leaf)) {
        throw "Specified CaddyPath does not exist: $resolvedPath"
    }

    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $resolvedPath
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    foreach ($arg in $ArgumentList) {
        [void] $psi.ArgumentList.Add($arg)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $psi
    [void] $process.Start()
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    $exitCode = $process.ExitCode
    $process.Dispose()

    if ($exitCode -ne 0) {
        $detail = if (-not [string]::IsNullOrWhiteSpace($stderr)) { $stderr.Trim() } else { $stdout.Trim() }
        throw "caddy.exe exited with code $exitCode. $detail"
    }

    return $stdout
}
