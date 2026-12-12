#!/bin/bash
# Builds a CN overlay directory inside this (EN) repo from a CN repo checkout, gate first.
# usage: deploy/overlays/build_overlay_pack.sh CN_REPO BASE_REF NAME [EXTRA_FILE ...]
# Writes deploy/overlays/NAME/{overlay_NAME.tar.gz,files.txt,SHA256SUMS,gate/}. The pin commit / deploy script steps stay manual.
set -euo pipefail
[ $# -ge 3 ] || { sed -n '2,5p' "$0"; exit 2; }
CN=$1; BASE=$2; NAME=$3; shift 3
HERE=$(cd "$(dirname "$0")" && pwd)
OUT="$HERE/$NAME"
bash "$CN/deploy/build_overlay.sh" "$BASE" "$OUT" "$@"
mv "$OUT/overlay.tar.gz" "$OUT/overlay_$NAME.tar.gz"
( cd "$OUT" && sha256sum "overlay_$NAME.tar.gz" > SHA256SUMS )
echo "pack ready: $OUT"
