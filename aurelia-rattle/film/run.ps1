#requires -Version 7.0
param(
    [ValidateSet('h264_nvenc', 'libx264')]
    [string] $Encoder = 'h264_nvenc'
)
$ErrorActionPreference = 'Stop'
$Encoder = $Encoder.ToLowerInvariant()
$id = [guid]::NewGuid().ToString('D')
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$outputDir = Join-Path $root "output/RattleFilm/$id"
$partial = Join-Path $outputDir 'scene.partial.mp4'
$final = Join-Path $outputDir 'scene.mp4'
$ffmpeg = 'C:/ffmpeg/bin/ffmpeg.exe'

# Keep the binary stream in the WSL pipeline. Only the two timers use stdout.
$render = @'
set -euo pipefail
HOME="$(getent passwd "$(id -u)" | cut -d: -f6)"
[[ "$HOME" == /* ]] || exit 2
export HOME
build="$HOME/Aurelia-Rattle/film/$1"
mkdir -p -- ../../output/RattleFilm
mkdir -- "../../output/RattleFilm/$1"
encoder=$2
output=$3
case "$encoder" in
    h264_nvenc) opts=(-preset p5 -tune hq -rc vbr -cq 16 -b:v 0) ;;
    libx264) opts=(-crf 16 -preset medium) ;;
    *) exit 2 ;;
esac

exec 3>&2
export_film() {
    local TIMEFORMAT='export_seconds=%3R'
    time "$build/app" <scene.ptx 2>&3 |
        /mnt/c/ffmpeg/bin/ffmpeg.exe -hide_banner -loglevel error -n -xerror \
            -f rawvideo -pix_fmt rgb24 -video_size 3840x1620 -framerate 30 -i pipe:0 \
            -an -pix_fmt yuv420p -vf scale=out_color_matrix=bt709 \
            -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
            -c:v "$encoder" "${opts[@]}" -movflags +faststart "$output" >&3 2>&3
}
TIMEFORMAT='build_export_seconds=%3R'
{
    time {
        /bin/bash build.sh "$build" </dev/null >&3 2>&3
        export_film
    }
} 2>&1
exit 0
'@

# Read the shell program from stdin to preserve quotes across PowerShell versions.
$wslArgs = @(
    '-d', 'Ubuntu', '--cd', $PSScriptRoot, '--exec', '/usr/bin/env', '-i',
    'PATH=/usr/bin:/bin', 'LANG=C.UTF-8', 'CUDA_CACHE_DISABLE=1',
    '/bin/bash', '--noprofile', '--norc', '-s', '--', $id, $Encoder, $partial
)
Write-Output "encoder=$Encoder run=$id"
$timings = $render.Replace("`r", '') + "`n" | & wsl.exe @wslArgs
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("WSL build or export failed ($id) $timings")
    exit $LASTEXITCODE
}
if ($timings.Count -ne 2 -or $timings[0] -notmatch '^export_seconds=\d+\.\d{3}$' -or
    $timings[1] -notmatch '^build_export_seconds=\d+\.\d{3}$') {
    throw "Unexpected timing output ($id) $timings"
}
Write-Output $timings

$timer = [Diagnostics.Stopwatch]::StartNew()
$frames = & $ffmpeg -hide_banner -loglevel error -xerror -i $partial -map 0:v:0 -fps_mode passthrough -f framemd5 -
$timer.Stop()
if ($LASTEXITCODE -ne 0) {
    [Console]::Error.WriteLine("Decode failed ($partial)")
    exit $LASTEXITCODE
}
if (!($frames -match '^#dimensions 0:\s*3840x1620$') -or !($frames -match '^#tb 0:\s*1/30$')) {
    throw "Unexpected dimensions or time base ($partial)"
}
$count = 0
$previous = ''
foreach ($row in $frames) {
    if ($row.StartsWith('#')) { continue }
    # stream index, DTS, PTS, duration, size, MD5
    if ($row -notmatch '^\s*0,\s*-?\d+,\s*(\d+),\s*1,\s*\d+,\s*([0-9a-f]{32})\s*$' -or
        [long]$Matches[1] -ne $count -or $Matches[2] -eq $previous) {
        throw "Unexpected or repeated frame $count ($partial) $row"
    }
    $previous = $Matches[2]
    $count++
}
if ($count -ne 360) { throw "Expected 360 frames, decoded $count ($partial)" }
[IO.File]::Move($partial, $final)
Write-Output ('decode_seconds=' + $timer.Elapsed.TotalSeconds.ToString('F3', [cultureinfo]::InvariantCulture))
Write-Output "3840x1620 30 fps $count frames 12.000 s"
Write-Output $final
