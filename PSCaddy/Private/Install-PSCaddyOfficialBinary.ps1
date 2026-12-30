function Get-PSCaddyWindowsArchitecture {
    if (-not $IsWindows) { throw 'PSCaddy installation targets Windows.' }
    switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture) {
        X64 { return 'amd64' }
        Arm64 { return 'arm64' }
        default { throw 'Unsupported Windows architecture.' }
    }
}

function Get-PSCaddyOfficialRelease {
    param([string]$Version)
    $endpoint = if ($Version) { "https://api.github.com/repos/caddyserver/caddy/releases/tags/v$Version" }
                else { 'https://api.github.com/repos/caddyserver/caddy/releases/latest' }
    $release = Invoke-RestMethod -Uri $endpoint -TimeoutSec 30 -ErrorAction Stop
    if ($release.draft -or $release.prerelease -or $release.tag_name -notmatch '^v\d+\.\d+\.\d+$') {
        throw 'The requested Caddy release is not a stable release.'
    }
    if ($Version -and $release.tag_name -ne "v$Version") { throw 'Unexpected Caddy release version.' }
    $versionNumber = $release.tag_name.Substring(1)
    $arch = Get-PSCaddyWindowsArchitecture
    $expected = "caddy_${versionNumber}_windows_${arch}.zip"
    $asset = @($release.assets | Where-Object Name -CEQ $expected)
    if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:[a-fA-F0-9]{64}$') {
        throw "No unique official archive with a SHA-256 digest: $expected"
    }
    $expectedUrl = "https://github.com/caddyserver/caddy/releases/download/$($release.tag_name)/$expected"
    if ($asset[0].browser_download_url -cne $expectedUrl) { throw 'Unexpected upstream asset URL.' }
    [pscustomobject]@{ Version=$versionNumber; Architecture=$arch; Url=$expectedUrl; SHA256=$asset[0].digest.Substring(7); Name=$expected }
}

function Save-PSCaddyOfficialBinary {
    param(
        [Parameter(Mandatory)]$Release,
        [Parameter(Mandatory)][string]$Directory
    )
    $directoryPath = [IO.Path]::GetFullPath($Directory)
    $null = New-Item -ItemType Directory -Path $directoryPath -Force
    $stage = Join-Path $directoryPath ('.pscaddy-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $stage
    try {
        $zip = Join-Path $stage $Release.Name
        Invoke-WebRequest -Uri $Release.Url -OutFile $zip -TimeoutSec 120 -ErrorAction Stop
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ine $Release.SHA256) {
            throw 'Caddy archive SHA-256 mismatch; nothing installed.'
        }
        # Use only the exact upstream executable and notices, not arbitrary archive paths.
        $archive = [IO.Compression.ZipFile]::OpenRead($zip)
        try {
            foreach ($name in @('caddy.exe','LICENSE','NOTICE','README.md')) {
                $entry = $archive.GetEntry($name)
                if ($null -eq $entry) {
                    if ($name -in @('caddy.exe','LICENSE')) { throw "Official archive missing $name" }
                    continue
                }
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,(Join-Path $stage $name),$false)
            }
        } finally { $archive.Dispose() }
        $exe = Join-Path $stage 'caddy.exe'
        $actual = Get-CaddyVersion -CaddyPath $exe
        if ($actual.Version.ToString() -ne $Release.Version) { throw 'Downloaded Caddy version mismatch.' }
        # Keep third-party notices alongside the executable; do not alter unrelated files.
        foreach ($name in @('LICENSE','NOTICE','README.md')) {
            $source = Join-Path $stage $name
            if (Test-Path -LiteralPath $source -PathType Leaf) {
                Copy-Item -LiteralPath $source -Destination (Join-Path $directoryPath "Caddy-$name") -Force
            }
        }
        $target = Join-Path $directoryPath 'caddy.exe'
        [IO.File]::Move($exe,$target,$true)
        return $target
    } finally {
        # Only remove this unique staging directory, after verifying its containment.
        $resolved = (Resolve-Path -LiteralPath $stage -ErrorAction SilentlyContinue).ProviderPath
        if ($resolved -and [IO.Path]::GetDirectoryName($resolved) -eq $directoryPath -and [IO.Path]::GetFileName($resolved) -like '.pscaddy-*') {
            Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
