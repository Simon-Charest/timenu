[CmdletBinding()]
param(
    [string]$Xdt99Path = 'C:\xdt99',
    [string]$Python = 'python'
)

# Builds both menus with xdt99 into build\, as TIFILES programs.

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$sourceDirectory = Join-Path $projectRoot 'src'
$buildDirectory = Join-Path $projectRoot 'build'
New-Item -ItemType Directory -Path $buildDirectory -Force | Out-Null

function Invoke-Xdt99([string]$Tool, [string[]]$Arguments) {
    & $Python (Join-Path $Xdt99Path $Tool) @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Tool failed with exit code $LASTEXITCODE." }
}

# LOADER and CLEAN run in small free areas of the scratchpad; bigger ones would
# overwrite memory in use.
$listing = Join-Path $buildDirectory 'timenuasm.lst'
Invoke-Xdt99 'xas99.py' @('-R', '-i', (Join-Path $sourceDirectory 'timenuasm.a99'), '-L', $listing, '-o', (Join-Path $buildDirectory 'timenuasm.img'))
foreach ($part in @(@('LDLEN', 64), @('CLLEN', 42))) {
    $match = Select-String -LiteralPath $listing -Pattern "^\d+\s+([0-9A-F]{4})\s+$($part[0])\s+EQU"
    if (-not $match) { throw "$($part[0]) was not found in the listing." }
    $size = [Convert]::ToInt32($match.Matches[0].Groups[1].Value, 16)
    if ($size -gt $part[1]) { throw "$($part[0]) is $size bytes; the limit is $($part[1])." }
}

Invoke-Xdt99 'xbas99.py' @('-c', (Join-Path $sourceDirectory 'timenuxb.xb'), '-o', (Join-Path $buildDirectory 'timenuxb.prg'))
foreach ($item in @(@('timenuasm.img', 'TIMENUASM'), @('timenuxb.prg', 'TIMENUXB'))) {
    $output = Join-Path $buildDirectory ($item[1].ToLowerInvariant() + '.tfi')
    Invoke-Xdt99 'xdm99.py' @('-T', (Join-Path $buildDirectory $item[0]), '-t', '-f', 'PROGRAM', '-n', $item[1], '-o', $output)
    Write-Host "Built $output"
}
