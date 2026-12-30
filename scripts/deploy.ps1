[CmdletBinding()]
param(
    [string]$EnvFile = (Join-Path (Split-Path -Parent $PSScriptRoot) '.env'),
    [string]$RemoteDirectory = '/home/tipi/tipi_disk',
    [string]$Xdt99Path = 'C:\xdt99',
    [string]$Python = 'python',
    [string]$Message = 'Update TI-Menu'
)

# Commits every change, with -Message as the commit message, and pushes the
# current branch to GitHub. Then builds both menus and copies them to the TIPI's
# root, as TIMENUASM and TIMENUXB. If the push fails, nothing is copied.
#
# The TIPI's HOST, PORT, LOGIN_NAME and PASSWORD come from .env; copy
# .env.example to .env and fill it in, or pass another file with -EnvFile.
# PORT may be left empty (22), and so may PASSWORD, in which case scp uses an
# SSH key or asks for it. The TIPI's host key must already be known: connect
# once with ssh to accept it.

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$buildDirectory = Join-Path $projectRoot 'build'

if (git -C $projectRoot status --porcelain) {
    git -C $projectRoot add --all
    if ($LASTEXITCODE -ne 0) { throw "git add failed with exit code $LASTEXITCODE." }
    git -C $projectRoot commit -m $Message
    if ($LASTEXITCODE -ne 0) { throw "git commit failed with exit code $LASTEXITCODE." }
}
git -C $projectRoot push origin HEAD
if ($LASTEXITCODE -ne 0) { throw "Pushing to GitHub failed with exit code $LASTEXITCODE." }
Write-Host 'Pushed to GitHub'

if (-not (Test-Path -LiteralPath $EnvFile -PathType Leaf)) {
    throw "Settings file not found: $EnvFile. Copy .env.example to .env and fill it in."
}
$settings = @{}
foreach ($line in Get-Content -LiteralPath $EnvFile) {
    if ($line -match '^\s*([A-Za-z_]+)\s*=\s*(.*?)\s*$') {
        $settings[$Matches[1]] = $Matches[2] -replace '^(["''])(.*)\1$', '$2'
    }
}
foreach ($name in 'HOST', 'LOGIN_NAME') {
    if (-not $settings[$name]) { throw "$name is not set in $EnvFile." }
}
$port = if ($settings['PORT']) { $settings['PORT'] } else { '22' }
$target = "$($settings['LOGIN_NAME'])@$($settings['HOST']):$RemoteDirectory/"

& (Join-Path $PSScriptRoot 'build.ps1') -Xdt99Path $Xdt99Path -Python $Python

# TI file names have no extension, so the copies are sent without .tfi.
$temporaryDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('timenu-deploy-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temporaryDirectory | Out-Null
$askpassVariables = 'SSH_ASKPASS', 'SSH_ASKPASS_REQUIRE', 'TIMENU_PASSWORD'
$savedEnvironment = @{}
foreach ($name in $askpassVariables) { $savedEnvironment[$name] = [Environment]::GetEnvironmentVariable($name) }
try {
    $scpOptions = @('-P', $port, '-o', 'StrictHostKeyChecking=yes')
    if ($settings['PASSWORD']) {
        # scp gets the password by running this helper, which reads it from the
        # environment, so it is never on a command line or in another file.
        $askpass = Join-Path $temporaryDirectory 'askpass.cmd'
        Set-Content -LiteralPath $askpass -Encoding Ascii -Value '@powershell -NoProfile -Command "[Console]::Out.Write($env:TIMENU_PASSWORD)"'
        $env:SSH_ASKPASS = $askpass
        $env:SSH_ASKPASS_REQUIRE = 'force'
        $env:TIMENU_PASSWORD = $settings['PASSWORD']
        $scpOptions += '-o', 'NumberOfPasswordPrompts=1'
    }
    $files = foreach ($name in 'TIMENUASM', 'TIMENUXB') {
        $file = Join-Path $temporaryDirectory $name
        Copy-Item -LiteralPath (Join-Path $buildDirectory "$($name.ToLowerInvariant()).tfi") -Destination $file
        $file
    }
    scp @scpOptions $files $target
    if ($LASTEXITCODE -ne 0) { throw "Copying to $target failed with exit code $LASTEXITCODE." }
}
finally {
    foreach ($name in $askpassVariables) { [Environment]::SetEnvironmentVariable($name, $savedEnvironment[$name]) }
    Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force
}
Write-Host "Copied TIMENUASM and TIMENUXB to $target"
