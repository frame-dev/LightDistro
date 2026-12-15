param([Parameter(Mandatory)][string] $Package)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

function Get-LightDistroDigest {
    param([string] $Path)
    $stream = [IO.File]::OpenRead($Path)
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        return [BitConverter]::ToString($sha256.ComputeHash($stream)).Replace('-', '')
    } finally {
        $stream.Dispose()
        $sha256.Dispose()
    }
}

foreach ($path in @($Package, "$Package.sha256", "$Package.inputs")) {
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
}
$inputs = @(Get-Content -LiteralPath "$Package.inputs")
# The Dockerfile is written last. Reject a truncated manifest from an interrupted build.
if ($inputs.Count -lt 2 -or $inputs[-1] -notmatch '  builder/Dockerfile\.wsl$' -or
    $inputs[0] -ne (Get-Content -Raw -LiteralPath "$Package.sha256").Trim()) {
    return $false
}
foreach ($line in $inputs[1..($inputs.Count - 1)]) {
    if ($line -notmatch '^([0-9a-f]{64})  ((?:builder|scripts|config|wsl)/[a-z0-9._/-]+)$') { return $false }
    $expected, $relative = $Matches[1], $Matches[2]
    if ($relative.Contains('..')) { return $false }
    $source = Join-Path $root $relative
    if (!(Test-Path -LiteralPath $source -PathType Leaf) -or
        (Get-LightDistroDigest $source) -ne $expected) { return $false }
}
if ($inputs[0] -ne "$(Get-LightDistroDigest $Package)  LightDistro.wsl") {
    throw 'Invalid WSL package checksum. Rebuild with build.cmd -Wsl.'
}
return $true
