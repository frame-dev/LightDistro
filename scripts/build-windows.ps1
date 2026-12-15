#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateRange(1, 1024)]
    [int] $Jobs = $(if ($env:JOBS) { $env:JOBS } else { 4 }),
    [ValidatePattern('^([0-9]+\.[0-9]+(\.[0-9]+)?)?$')]
    [string] $KernelVersion = $env:KERNEL_VERSION,
    [string] $DebianImage = $env:LIGHTDISTRO_DEBIAN_IMAGE,
<<<<<<< HEAD
    [switch] $Arm64,
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    [switch] $Wsl,
    [switch] $Both,
    [switch] $InstallWsl,
    [switch] $NoPause
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$outputDir = Join-Path $root 'artifacts'

function Find-DockerDesktop {
    $dirs = @("$env:LOCALAPPDATA\Programs\DockerDesktop", "$env:ProgramFiles\Docker\Docker")
    if ($docker) { $dirs += [IO.Path]::GetFullPath((Join-Path (Split-Path $docker) '..\..')) }
    foreach ($dir in $dirs) {
        if ((Test-Path -LiteralPath "$dir\Docker Desktop.exe") -and
            (Test-Path -LiteralPath "$dir\resources\bin\docker.exe")) { return $dir }
    }
}

function Get-DockerServerOS {
    if (!$docker) { return }
    # A stopped engine is expected on first launch.
    $ErrorActionPreference = 'Continue'
    $result = & $docker info --format '{{.OSType}}' 2>&1
    if ($LASTEXITCODE -eq 0) { return ($result | Where-Object { $_ -is [string] } | Select-Object -Last 1) }
    if ("$result" -match 'permission denied|access is denied|Zugriff verweigert') {
        throw "Docker denied access. Run build.cmd as the user who runs Docker Desktop. $result"
    }
}

function Initialize-Wsl {
    param([version] $MinimumVersion = '2.1.5')
    $wslExe = "$env:SystemRoot\System32\wsl.exe"
    if (!(Test-Path -LiteralPath $wslExe)) { throw 'Update Windows to a version with WSL 2 support.' }
    # Windows PowerShell 5.1 treats even redirected stderr as an error when
    # the inbox wsl.exe reports that WSL has not been installed yet.
    $ErrorActionPreference = 'Continue'
    $version = (& $wslExe --version 2>$null | Out-String) -replace "\x00", ''
    $ErrorActionPreference = 'Stop'
    if ($LASTEXITCODE -eq 0 -and $version -match '\d+\.\d+\.\d+(\.\d+)?') {
        if ([version]$Matches[0] -ge $MinimumVersion) { return }
        $options = '--update --web-download'
    } else {
        $options = '--install --no-distribution --web-download'
    }
    Write-Host "Setting up WSL 2. Approve the Windows administrator prompt if requested."
    $process = Start-Process -FilePath $wslExe -ArgumentList $options -Verb RunAs -Wait -PassThru -WindowStyle Hidden
    if ($process.ExitCode -notin 0, 3010) { throw "WSL setup failed (exit $($process.ExitCode)). Run wsl $options for details." }
    if ($process.ExitCode -eq 3010 -or $options.StartsWith('--install')) {
        throw 'WSL setup completed. Restart Windows and rerun the same launcher.'
    }
}

function Install-DockerDesktop {
<<<<<<< HEAD
    if ($hostArch -eq 'ARM64') {
        throw 'Install Docker Desktop for Windows on Arm and start its Linux engine before retrying.'
    }
=======
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    Write-Host 'Downloading Docker Desktop for Windows...'
    $url = 'https://desktop.docker.com/win/main/amd64/Docker%20Desktop%20Installer.exe'
    $installer = Join-Path $env:TEMP "DockerDesktop-$([guid]::NewGuid()).exe"
    try {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $installer
        $signature = Get-AuthenticodeSignature -LiteralPath $installer
        if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '^CN="?Docker,? Inc\.?"?,') {
            throw 'Could not verify the Docker Desktop installer signature. Installation cancelled.'
        }
        Write-Host 'Installing Docker Desktop for the current user...'
        $process = Start-Process -FilePath $installer -ArgumentList 'install --user --quiet --backend=wsl-2' -Wait -PassThru -WindowStyle Hidden
        if ($process.ExitCode -eq 3010) { throw 'Restart Windows and run build.cmd again.' }
        if ($process.ExitCode -ne 0) { throw "Docker Desktop installation failed (exit $($process.ExitCode))." }
    } finally {
        Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
    }
}

function Initialize-Docker {
    $server = Get-DockerServerOS
    if (!$server) {
        Initialize-Wsl
        $desktop = Find-DockerDesktop
        if (!$desktop) {
            Install-DockerDesktop
            $desktop = Find-DockerDesktop
            if (!$desktop) { throw 'Docker Desktop not found after installation. Reopen build.cmd.' }
        }
        $script:docker = "$desktop\resources\bin\docker.exe"
        Write-Host 'Starting Docker Desktop. Complete any first-run prompts in Docker Desktop.'
        Start-Process -FilePath "$desktop\Docker Desktop.exe" -WindowStyle Hidden
        $deadline = (Get-Date).AddMinutes(5)
        do {
            Start-Sleep -Seconds 3
            $server = Get-DockerServerOS
        } until ($server -or (Get-Date) -ge $deadline)
        if (!$server) { throw 'Docker did not become ready. Check Docker Desktop, virtualization and WSL 2, then rerun build.cmd.' }
    }
    if ($server -ne 'linux') { throw 'Switch Docker Desktop to Linux containers and run build.cmd again.' }
}

function Invoke-Docker {
    & $docker @args
    if ($LASTEXITCODE -ne 0) { throw "docker $($args[0]) failed (exit $LASTEXITCODE)." }
}

function Invoke-DockerBuild {
    if ($DebianImage) {
        Invoke-Docker build --build-arg "DEBIAN_IMAGE=$DebianImage" @args
        return
    }

    # BuildKit reports progress on stderr. Stream it and inspect only the
    # registry failure, so an unrelated HTTP 429 in a RUN step is not retried.
    $rateLimited = $false
    $ErrorActionPreference = 'Continue'
    & $docker build @args 2>&1 | ForEach-Object {
        $line = "$_"
        Write-Host $line
        if ($line -match '(registry-1\.docker\.io/v2/library/debian/|docker\.io/library/debian:trixie|auth\.docker\.io/token).*(429\b|too many requests|toomanyrequests|pull rate limit)') {
            $rateLimited = $true
        }
    }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($code -eq 0) { return }
    if (!$rateLimited) { throw "docker build failed (exit $code)." }

    $script:DebianImage = 'public.ecr.aws/docker/library/debian:trixie'
    Write-Warning "Docker Hub rate limited Debian. Using $DebianImage for the rest of this build."
    Invoke-Docker build --build-arg "DEBIAN_IMAGE=$DebianImage" @args
}

function Install-LightDistroFonts {
    param([string] $Package)
    # Windows Terminal renders WSL text on the host. Use only the four Hack
    # faces from the verified package and keep existing installations intact.
    $key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    $fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $styles = [ordered]@{ Regular = 'Hack'; Bold = 'Hack Bold'; Italic = 'Hack Italic'; BoldItalic = 'Hack Bold Italic' }
    $missing = @{}
    foreach ($style in $styles.Keys) {
        $name = "$($styles[$style]) (TrueType)"
        if (![Microsoft.Win32.Registry]::GetValue("HKEY_LOCAL_MACHINE\$key", $name, $null) -and
            ![Microsoft.Win32.Registry]::GetValue("HKEY_CURRENT_USER\$key", $name, $null)) {
            $missing["Hack-$style.ttf"] = $name
        }
    }
    if (!$missing.Count) { return }

    $stage = Join-Path $env:TEMP "LightDistro-fonts-$([guid]::NewGuid())"
    [IO.Directory]::CreateDirectory($stage) | Out-Null
    try {
        [string[]] $entries = foreach ($file in $missing.Keys) { "usr/share/fonts/truetype/hack/$file" }
        & "$env:SystemRoot\System32\tar.exe" -xf $Package -C $stage --strip-components 5 @entries
        if ($LASTEXITCODE -ne 0) { throw 'Could not extract Hack. Rebuild with build.cmd -Wsl.' }
        [IO.Directory]::CreateDirectory($fontDir) | Out-Null
        foreach ($file in $missing.Keys) {
            $target = Join-Path $fontDir "LightDistro-$file"
            if (!(Test-Path -LiteralPath $target)) { [IO.File]::Copy((Join-Path $stage $file), $target) }
            [Microsoft.Win32.Registry]::SetValue("HKEY_CURRENT_USER\$key", $missing[$file], $target)
        }
        Write-Host 'Installed Hack for the current user. Restart Windows Terminal to refresh fonts.'
    } finally {
        foreach ($file in $missing.Keys) {
            Remove-Item -LiteralPath (Join-Path $stage $file) -Force -ErrorAction SilentlyContinue
        }
        [IO.Directory]::Delete($stage)
    }
}

function Invoke-WslPackage {
    $package = Join-Path $outputDir 'LightDistro.wsl'
    if ($InstallWsl) { Initialize-Wsl -MinimumVersion '2.4.4' }
    if ($Wsl -or $Both -or !(& "$PSScriptRoot/test-wsl-package.ps1" -Package $package)) {
        Initialize-Docker
        Write-Host "Building LightDistro for WSL 2 from $root..."
        Invoke-DockerBuild --platform linux/amd64 -f builder/Dockerfile.wsl --output 'type=local,dest=artifacts' .
        if (!(& "$PSScriptRoot/test-wsl-package.ps1" -Package $package)) { throw 'WSL build inputs changed. Rebuild with build.cmd -Wsl.' }
    }
    Write-Host "Verified $package" -ForegroundColor Green
    if ($InstallWsl) {
        try { Install-LightDistroFonts -Package $package }
        catch { Write-Warning "Windows font installation skipped. $($_.Exception.Message)" }
        Write-Host 'Registering LightDistro. Choose a Linux username and password on first launch.'
        & "$env:SystemRoot\System32\wsl.exe" --install --from-file $package --name LightDistro --version 2
        if ($LASTEXITCODE -ne 0) {
            throw 'WSL installation failed. If LightDistro is already installed, start it with wsl -d LightDistro.'
        }
    }
}

try {
    Set-Location -LiteralPath $root
<<<<<<< HEAD
    $hostArch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
    if ($hostArch -ne 'AMD64' -and !($Arm64 -and $hostArch -eq 'ARM64')) {
        throw 'Use build.cmd -Arm64 on Windows on Arm. The AMD64 build requires 64-bit Intel/AMD Windows.'
    }
    $docker = (Get-Command docker.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    [IO.Directory]::CreateDirectory($outputDir) | Out-Null
    if ($Arm64) {
        if ($Wsl -or $Both -or $InstallWsl -or $KernelVersion) {
            throw 'Use -Arm64 alone. This ISO uses the Debian ARM64 kernel.'
        }
        Initialize-Docker
        Write-Host "Building the LightDistro ARM64 UEFI ISO from $root..."
        Invoke-DockerBuild --platform linux/arm64 -f builder/Dockerfile.arm64 --output 'type=local,dest=artifacts' .
        $iso = Join-Path $outputDir 'LightDistro-arm64.iso'
        $stream = [IO.File]::OpenRead($iso)
        $hash = [Security.Cryptography.SHA256]::Create()
        try { $digest = [BitConverter]::ToString($hash.ComputeHash($stream)).Replace('-', '') }
        finally { $hash.Dispose(); $stream.Dispose() }
        if ((Get-Content -Raw -LiteralPath "$iso.sha256").Trim() -ne "$digest  LightDistro-arm64.iso") {
            throw 'ARM64 ISO checksum failed.'
        }
        Write-Host "Created and verified $iso" -ForegroundColor Green
        exit 0
    }
=======
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'Run this launcher on 64-bit Intel/AMD Windows.' }
    $docker = (Get-Command docker.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    [IO.Directory]::CreateDirectory($outputDir) | Out-Null
>>>>>>> a691b805772ff452dffef4b62eca037d982ded6b
    if ($Both -and ($Wsl -or $InstallWsl)) { throw 'Use -Both alone to build both images without installing.' }
    if ($Wsl -or $InstallWsl -or $Both) {
        Invoke-WslPackage
        if (!$Both) { exit 0 }
    }
    Initialize-Docker

    Write-Host "[1/3] Building the Linux kernel with $Jobs jobs..."
    Invoke-DockerBuild -f builder/Dockerfile.kernel -t lightdistro-kernel-builder .
    Invoke-Docker run --rm -e "JOBS=$Jobs" -e "KERNEL_VERSION=$KernelVersion" `
        -v lightdistro-kernel:/kernel -v "${outputDir}:/output" lightdistro-kernel-builder /scripts/build-kernel.sh

    Write-Host '[2/3] Building the LightDistro live ISO...'
    Invoke-DockerBuild --platform linux/amd64 -f builder/Dockerfile -t lightdistro-live-builder .
    Invoke-Docker run --rm --privileged --platform linux/amd64 `
        -v lightdistro-live:/build -v "${outputDir}:/output" lightdistro-live-builder /project/scripts/build-live.sh

    Write-Host '[3/3] Checking the ISO checksum, boot entries, kernel and installer...'
    Invoke-Docker run --rm --platform linux/amd64 -v "${outputDir}:/output:ro" lightdistro-live-builder /project/scripts/check-iso.sh
    Write-Host "Created and verified $outputDir\LightDistro-amd64.iso" -ForegroundColor Green
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
