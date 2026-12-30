function Get-PSCaddyCustomBuildSpec {
    param([string]$Version,[string[]]$Modules,[string]$Architecture)
    if (-not $Modules.Count) { throw 'Specify at least one Go module.' }
    foreach ($module in $Modules) {
        # Go module paths, optionally pinned to a tag or revision; replacements
        # and arbitrary command-line arguments are deliberately not accepted.
        if ($module -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]*\.[A-Za-z0-9.-]+/[A-Za-z0-9][A-Za-z0-9._~/-]*(?:@[A-Za-z0-9][A-Za-z0-9._+~-]*)?$' -or
            $module -match '(^|/)\.\.?(/|$)' -or $module -match '^github\.com/caddyserver/caddy/v2(?:@|$)') {
            throw "Invalid plugin module '$module'. Use a Go module path, optionally @version."
        }
    }
    $sorted=@($Modules | Sort-Object -CaseSensitive -Unique)
    $spec=[ordered]@{ RequestedVersion=($(if($Version){$Version}else{'latest'})); Architecture=$Architecture; Modules=$sorted }
    $json=$spec | ConvertTo-Json -Compress -Depth 4
    $id=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($json))).Substring(0,24).ToLowerInvariant()
    [pscustomobject]@{ Id=$id; RequestedVersion=$spec.RequestedVersion; Modules=$sorted; Architecture=$Architecture }
}

function Get-PSCaddyXcaddyPath {
    param([string]$Path,[string]$Stage,[string]$Architecture)
    if ($Path) {
        if (-not(Test-Path -LiteralPath $Path -PathType Leaf)) { throw "xcaddy executable not found: $Path" }
        return (Resolve-Path -LiteralPath $Path).ProviderPath
    }
    $command=Get-Command xcaddy.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }

    # Official pinned Windows xcaddy binary; verify the release asset digest.
    $tag='v0.4.7'
    $release=Invoke-RestMethod -Uri "https://api.github.com/repos/caddyserver/xcaddy/releases/tags/$tag" -TimeoutSec 30 -ErrorAction Stop
    if ($release.draft -or $release.prerelease -or $release.tag_name -ne $tag) { throw 'Unexpected xcaddy release.' }
    $name="xcaddy_0.4.7_windows_$Architecture.zip"
    $asset=@($release.assets | Where-Object Name -CEQ $name)
    $url="https://github.com/caddyserver/xcaddy/releases/download/$tag/$name"
    if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:[a-fA-F0-9]{64}$' -or $asset[0].browser_download_url -cne $url) {
        throw 'No matching official xcaddy archive with SHA-256 digest.'
    }
    $zip=Join-Path $Stage $name
    Invoke-WebRequest -Uri $url -OutFile $zip -TimeoutSec 120 -ErrorAction Stop
    if ((Get-FileHash -LiteralPath $zip).Hash -ine $asset[0].digest.Substring(7)) { throw 'xcaddy archive SHA-256 mismatch.' }
    $exe=Join-Path $Stage 'xcaddy.exe'
    $archive=[IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $entry=$archive.GetEntry('xcaddy.exe')
        if($null -eq $entry){throw 'Official xcaddy archive missing executable.'}
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$exe,$false)
    } finally { $archive.Dispose() }
    return $exe
}

function Read-PSCaddyCustomBuild {
    param($Spec,[string]$Directory)
    $target=Join-Path $Directory 'caddy.exe'
    $recordPath=Join-Path $Directory 'pscaddy-build.json'
    if (-not (Test-Path -LiteralPath $target -PathType Leaf) -or -not (Test-Path -LiteralPath $recordPath -PathType Leaf)) { return }
    try {
        $record=Get-Content -LiteralPath $recordPath -Raw | ConvertFrom-Json -ErrorAction Stop
        if ($record.Id -cne $Spec.Id -or $record.SHA256 -ine (Get-FileHash -LiteralPath $target).Hash) { return }
        $info=Get-CaddyVersion -CaddyPath $target
        if ($info.Version.ToString() -ne $record.Version) { return }
        [pscustomobject]@{Status='AlreadyInstalled';Version=$info.Version;Path=$target;Architecture=$Spec.Architecture;Modules=@($Spec.Modules);SHA256=$record.SHA256;Custom=$true}
    } catch { return }
}

function Install-PSCaddyCustomBinary {
    param($Spec,[string]$Directory,[string]$XcaddyPath)
    $go=Get-Command go.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $go) { throw 'Custom Caddy builds require the Go toolchain on PATH (https://go.dev/dl/).' }
    $requested=if($Spec.RequestedVersion -ne 'latest'){$Spec.RequestedVersion}else{''}
    $release=Get-PSCaddyOfficialRelease -Version $requested
    $directoryPath=[IO.Path]::GetFullPath($Directory)
    $null=New-Item -ItemType Directory -Path $directoryPath -Force
    $stage=Join-Path $directoryPath ('.pscaddy-custom-'+[guid]::NewGuid().ToString('N'))
    $null=New-Item -ItemType Directory -Path $stage
    try {
        $xcaddy=Get-PSCaddyXcaddyPath -Path $XcaddyPath -Stage $stage -Architecture $Spec.Architecture
        $output=Join-Path $stage 'caddy.exe'
        $arguments=@('build',"v$($release.Version)",'--output',$output)
        foreach ($module in $Spec.Modules) { $arguments+=@('--with',$module) }
        # Native argument list, not an interpolated shell command. Keep user
        # environment intact; launch in the isolated build directory.
        $psi=[Diagnostics.ProcessStartInfo]::new()
        $psi.FileName=$xcaddy
        $psi.WorkingDirectory=$stage
        $psi.UseShellExecute=$false
        $psi.CreateNoWindow=$true
        $psi.RedirectStandardOutput=$true
        $psi.RedirectStandardError=$true
        $psi.Environment['XCADDY_WHICH_GO']=$go.Source
        $null=$psi.Environment.Remove('XCADDY_SKIP_BUILD')
        $null=$psi.Environment.Remove('XCADDY_SKIP_CLEANUP')
        $psi.Environment['GOOS']='windows'
        $psi.Environment['GOARCH']=$Spec.Architecture
        foreach($argument in $arguments){$psi.ArgumentList.Add($argument)}
        $process=[Diagnostics.Process]::new()
        $process.StartInfo=$psi
        try{
            $null=$process.Start()
            $stdout=$process.StandardOutput.ReadToEndAsync()
            $stderr=$process.StandardError.ReadToEndAsync()
            if (-not $process.WaitForExit(900000)) {
                $process.Kill($true); $process.WaitForExit()
                throw 'xcaddy build timed out after 15 minutes.'
            }
            $outText=$stdout.GetAwaiter().GetResult()
            $errText=$stderr.GetAwaiter().GetResult()
            if ($process.ExitCode -ne 0) { throw "xcaddy build failed (exit $($process.ExitCode)):`n$errText`n$outText" }
        }finally{$process.Dispose()}
        if(-not(Test-Path -LiteralPath $output -PathType Leaf)){throw 'xcaddy produced no Caddy executable.'}
        $info=Get-CaddyVersion -CaddyPath $output
        if($info.Version.ToString() -ne $release.Version){throw "Custom Caddy version $($info.Version) differs from requested $($release.Version)."}
        $registered=@(Get-CaddyModule -CaddyPath $output)
        foreach($module in $Spec.Modules){
            $modulePath=($module -split '@',2)[0]
            if(-not @($registered | Where-Object { $_.package_url -ceq $modulePath -or $_.package_url -clike "$modulePath/*" }).Count){
                throw "Compiled module '$modulePath' did not register any Caddy modules."
            }
        }
        $hash=(Get-FileHash -LiteralPath $output).Hash
        $record=[ordered]@{Id=$Spec.Id;Version=$release.Version;Architecture=$Spec.Architecture;Modules=@($Spec.Modules);SHA256=$hash}
        $recordFile=Join-Path $stage 'pscaddy-build.json'
        $record | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $recordFile -Encoding utf8
        $target=Join-Path $directoryPath 'caddy.exe'
        [IO.File]::Move($output,$target,$true)
        [IO.File]::Move($recordFile,(Join-Path $directoryPath 'pscaddy-build.json'),$true)
        [pscustomobject]@{Status='Installed';Version=$info.Version;Path=$target;Architecture=$Spec.Architecture;Modules=@($Spec.Modules);SHA256=$hash;Custom=$true}
    } finally {
        $resolved=(Resolve-Path -LiteralPath $stage -ErrorAction SilentlyContinue).ProviderPath
        if($resolved -and [IO.Path]::GetDirectoryName($resolved) -eq $directoryPath -and [IO.Path]::GetFileName($resolved) -like '.pscaddy-custom-*'){
            Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
