$ErrorActionPreference = 'Stop'
function Assert-PSCaddy([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
    Write-Host "PASS: $Message"
}
function Get-TestBinary {
    $candidate = Join-Path (Split-Path -Parent $PSScriptRoot) '.artifacts/tools/caddy/caddy.exe'
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    $command = Get-Command caddy.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    throw 'Run task setup:test first, or install Caddy separately.'
}
function Get-FreePort {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback,0)
    try { $listener.Start(); return $listener.LocalEndpoint.Port }
    finally { $listener.Stop() }
}
function New-TestFolder {
    $base = Join-Path (Split-Path -Parent $PSScriptRoot) '.artifacts'
    $null = New-Item -ItemType Directory -Path $base -Force
    $folder = Join-Path $base ("PSCaddy test " + [guid]::NewGuid().ToString('N'))
    return (New-Item -ItemType Directory -Path $folder).FullName
}
function Wait-CaddyStopped([string]$Address) {
    for ($i=0; $i -lt 30; $i++) {
        if (-not (Get-CaddyStatus -AdminAddress $Address -TimeoutSec 1).Running) { return }
        Start-Sleep -Milliseconds 100
    }
    throw "Caddy did not stop at $Address"
}
