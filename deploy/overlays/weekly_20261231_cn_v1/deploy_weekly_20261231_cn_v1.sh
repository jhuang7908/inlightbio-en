#!/usr/bin/env bash
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
DRY_RUN="${DRY_RUN:-0}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAR="${TAR:-$SCRIPT_DIR/overlay_weekly_20261231_cn_v1.tar.gz}"
BACKUP_BASE="${BACKUP_BASE:-/root/inlight_backups_20261231_weekly}"
TS="$(date +%Y%m%d_%H%M%S)"
BDIR="$BACKUP_BASE/$TS"

[ -d "$ROOT" ] || { echo "FAIL_NO_ROOT $ROOT"; exit 1; }
[ -f "$TAR" ] || { echo "FAIL_NO_TAR $TAR"; exit 1; }

mapfile -t FILES < <(tar -tzf "$TAR")
echo "OVERLAY_FILES_COUNT ${#FILES[@]}"
[ "${#FILES[@]}" -gt 0 ] || { echo "FAIL_EMPTY_TAR"; exit 1; }

if [ "$DRY_RUN" = "1" ]; then
  exist=0; newly=0
  for f in "${FILES[@]}"; do
    if [ -e "$ROOT/$f" ]; then exist=$((exist+1)); else newly=$((newly+1)); fi
  done
  echo "DRY_RUN_OK root=$ROOT exist=$exist new=$newly total=${#FILES[@]}"
  exit 0
fi

mkdir -p "$BDIR/files"
RB="$BDIR/rollback.sh"
printf "#!/usr/bin/env bash\nset -euo pipefail\nROOT=%q\nBDIR=%q\n" "$ROOT" "$BDIR" > "$RB"

for f in "${FILES[@]}"; do
  if [ -e "$ROOT/$f" ]; then
    mkdir -p "$BDIR/files/$(dirname "$f")"
    cp -a "$ROOT/$f" "$BDIR/files/$f"
    printf 'cp -a "$BDIR/files/%s" "$ROOT/%s"\n' "$f" "$f" >> "$RB"
  else
    printf 'rm -f "$ROOT/%s"\n' "$f" >> "$RB"
  fi
done
echo 'echo "ROLLBACK_OK $ROOT"' >> "$RB"
chmod +x "$RB"

tar -xzf "$TAR" -C "$ROOT"
for f in "${FILES[@]}"; do
  [[ "$f" == */ ]] && continue; [ -f "$ROOT/$f" ] || { echo "FAIL_VERIFY_MISSING $f"; exit 1; }
done
echo "ROLLBACK_CMD bash $RB"
echo "DEPLOY_OK root=$ROOT files=${#FILES[@]}"
