<#
.SYNOPSIS
    Starts official Caddy with an explicit configuration on Windows.
.DESCRIPTION
    Uses the native caddy run command in a hidden background process.
    Waits for the matching loopback admin endpoint and exposes its PID and logs.
    No Windows service or certificate trust changes are made by PSCaddy.
    Caddy itself follows the supplied configuration; use plain HTTP recipes
    for isolated experiments.
.PARAMETER ConfigPath
    Path to a valid Caddyfile or JSON config.
.PARAMETER Config
    Native Caddy configuration object, including output from New-CaddyResponseConfig.
.PARAMETER AdminAddress
    Expected loopback administration address; must match the config.
.PARAMETER CaddyPath
    Explicit path to the official caddy.exe executable. Defaults to PATH lookup.
.PARAMETER TimeoutSec
    Maximum number of seconds to wait for the local administration endpoint.
.PARAMETER LogDirectory
    Directory for an isolated launch's config and logs. Defaults to the system temporary directory.
.EXAMPLE
    Start-Caddy -ConfigPath ./Caddyfile
.EXAMPLE
    New-CaddyResponseConfig -Body Hello -Port 8080 -AdminPort 2020 |
        Start-Caddy -AdminAddress 127.0.0.1:2020
#>
function Start-Caddy {
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName='File')]
    param(
        [Parameter(Mandatory, Position=0, ParameterSetName='File')]
        [string]$ConfigPath,
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName='Object')]
        [object]$Config,
        [string]$CaddyPath,
        [string]$AdminAddress='127.0.0.1:2019',
        [ValidateRange(1,300)][int]$TimeoutSec=30,
        [string]$LogDirectory
    )
    process {
        $exe = Resolve-PSCaddyExePath -CaddyPath $CaddyPath
        $null = Test-PSCaddyAdminLoopback -AdminAddress $AdminAddress
        if ($PSCmdlet.ParameterSetName -eq 'File') {
            $path = (Resolve-Path -LiteralPath $ConfigPath -ErrorAction Stop).ProviderPath
            $actual = Get-PSCaddyConfigAdminAddress -ConfigPath $path -CaddyPath $exe
        } else {
            if ($Config -is [string]) { throw 'Pass a native config object, not JSON text.' }
            if ($Config.admin.disabled) { throw 'The configuration disables the Caddy admin API.' }
            $actual = if ($Config.admin.listen) { [string]$Config.admin.listen } else { 'localhost:2019' }
        }
        $normalize = { param($a) $a -replace '^localhost:', '127.0.0.1:' }
        if ((& $normalize $actual) -ne (& $normalize $AdminAddress)) {
            throw "Config admin address '$actual' does not match '$AdminAddress'."
        }
        if (-not $PSCmdlet.ShouldProcess("Caddy ($AdminAddress)", 'Start native Caddy')) { return }
        $uri = [uri]"http://$AdminAddress"
        $client = [Net.Sockets.TcpClient]::new()
        try {
            $attempt = $client.ConnectAsync($uri.DnsSafeHost,$uri.Port)
            if ($attempt.Wait(1000) -and $client.Connected) { throw "Caddy admin port $AdminAddress is already in use." }
        } catch {
            if ($client.Connected) { throw }
        } finally { $client.Dispose() }
        if (-not $LogDirectory) { $LogDirectory = Join-Path ([IO.Path]::GetTempPath()) 'PSCaddy' }
        $launchDir = Join-Path $LogDirectory ([guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory -Path $launchDir -Force
        $launchDir = (Resolve-Path -LiteralPath $launchDir).ProviderPath
        if ($PSCmdlet.ParameterSetName -eq 'Object') {
            $path = Join-Path $launchDir 'caddy.json'
            $Config | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $path -Encoding utf8
        }
        $stdout = Join-Path $launchDir 'stdout.log'
        $stderr = Join-Path $launchDir 'stderr.log'
        # Windows paths cannot contain quotation marks. Quote the single file argument;
        # Start-Process combines ArgumentList into the native command line.
        $arguments = 'run --config "' + $path + '"'
        if ([IO.Path]::GetExtension($path) -ne '.json') { $arguments += ' --adapter caddyfile' }
        $p = Start-Process -FilePath $exe -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        try {
            $sw = [Diagnostics.Stopwatch]::StartNew()
            do {
                $p.Refresh()
                if ($p.HasExited) { throw "Caddy exited with code $($p.ExitCode). See $stderr" }
                if (Test-PSCaddyAdminEndpointActive -AdminAddress $AdminAddress -TimeoutSec 1) {
                    return [pscustomobject]@{ Status='Started'; ProcessId=$p.Id; CaddyPath=$exe; ConfigPath=$path; AdminAddress=$AdminAddress; LogDirectory=$launchDir }
                }
                Start-Sleep -Milliseconds 100
            } while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec)
            throw "Caddy was not ready within $TimeoutSec seconds. See $stderr"
        } catch {
            $p.Refresh()
            if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
            throw
        } finally { $p.Dispose() }
    }
}

