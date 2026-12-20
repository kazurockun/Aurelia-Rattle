#!/usr/bin/env bash
set -euo pipefail

source "$HOME/Aurelia-Rattle/env.sh"
if [[ $# != 1 || $1 != "$D/film/"* || ! ${1##*/} =~ ^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$ || ${1%/*} != "$D/film" ]]; then
    echo "usage: bash build.sh $D/film/<UUID>" >&2
    exit 2
fi
mkdir -p "$D/film"
mkdir -- "$1"
export TMPDIR="$1"
src=$(realpath -- "$(dirname -- "$0")/main.rt")
cd "$1"

rattle="$R/build/rattle"
stage="$R/build/stage5"
common=(--crate-name app --library-crates core,os,access,heap,global,alloc,std)
objects=("$stage"/{core,os,access,heap,global,alloc,std}.object app.object)

"$rattle" object --baseline "${common[@]}" --output app.object \
    --interface "$stage/core.interface" --codegen-interface "$stage/core.codegen-interface" \
    --interface "$stage/std.interface" --codegen-interface "$stage/std.codegen-interface" "$src"
"$rattle" imports "${common[@]}" --output imports.o "${objects[@]}"
cc imports.o -L/usr/lib/wsl/lib -lcuda -o image
"$rattle" link --unproved "${common[@]}" --image image --foreign-stack 2097152 \
    --output app "${objects[@]}"
chmod +x app
