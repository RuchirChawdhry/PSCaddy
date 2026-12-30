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
        [string] $CaddyPath,
        [switch] $AcceptFormatDifference
    )

    $resolvedPath = Resolve-PSCaddyExePath -CaddyPath $CaddyPath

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
    # Read stdout and stderr concurrently: sequential ReadToEnd calls can
    # deadlock if the child fills one stream buffer while we block on the other.
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $process.WaitForExit()
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    $exitCode = $process.ExitCode
    $process.Dispose()

    if ($exitCode -ne 0 -and -not ($AcceptFormatDifference -and $exitCode -eq 1 -and $stdout -and $stderr -match 'Caddyfile input is not formatted')) {
        $detail = if (-not [string]::IsNullOrWhiteSpace($stderr)) { $stderr.Trim() } else { $stdout.Trim() }
        throw "caddy.exe exited with code $exitCode. $detail"
    }

    return $stdout
}


