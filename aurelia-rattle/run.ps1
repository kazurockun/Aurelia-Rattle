#requires -Version 7.0
$ErrorActionPreference = 'Stop'

$id = [guid]::NewGuid().ToString('D')
$outputDir = Join-Path (Split-Path -Parent $PSScriptRoot) "output/RattlePTX/$id"
$ppm = Join-Path $outputDir 'scene.ppm'
$png = Join-Path $outputDir 'scene.png'

# Pass only the UUID as a positional argument. Keep binary stdout inside WSL.
$render = @'
set -euo pipefail
set -C
HOME="$(getent passwd "$(id -u)" | cut -d: -f6)"
[[ "$HOME" == /* ]] || exit 2
export HOME
build="$HOME/Aurelia-Rattle/ptx/$1"
out="../output/RattlePTX/$1"
mkdir -p -- ../output/RattlePTX
mkdir -- "$out"
/bin/bash build.sh "$build"
"$build/app" <scene.ptx >"$out/scene.ppm"
'@

$wslArgs = @(
    '-d', 'Ubuntu', '--cd', $PSScriptRoot, '--exec', '/usr/bin/env', '-i',
    'PATH=/usr/bin:/bin', 'LANG=C.UTF-8', 'CUDA_CACHE_DISABLE=1',
    '/bin/bash', '--noprofile', '--norc', '-c', $render.Replace("`r", ''), 'render', $id
)
& wsl.exe @wslArgs
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("WSL build or render failed ($id)")
    exit $LASTEXITCODE
}
if ((Get-Item -LiteralPath $ppm).Length -ne 6220817) {
    throw "Unexpected PPM size ($ppm)"
}

& 'C:/ffmpeg/bin/ffmpeg.exe' -hide_banner -loglevel error -n -i $ppm -frames:v 1 -pix_fmt rgb24 -update 1 $png
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("PNG conversion failed ($id)")
    exit $LASTEXITCODE
}
if ((Get-Item -LiteralPath $png).Length -eq 0) {
    throw "Empty PNG ($png)"
}
Write-Output $png
