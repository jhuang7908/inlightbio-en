#!/bin/bash
# InLight CN weekly 2026-12-24 overlay, v9f.
# Same site files as v9e. Adds a pre-change check of the current index.html.
# Deletes nothing except files this overlay itself added, and only during rollback.
# Usage: bash deploy_weekly_20261224_cn_v9f.sh
# Optional: ROOT=/path/to/webroot SITE=https://inlightbio.cn
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
TAR="overlay_weekly_20261224_cn_v9f.tar.gz"
TAR_SHA="b0e68b6921b5a9f55a2c292583d24bbf65b71c56783f2c78cf8ae650991ac486"
EXPECT_INDEX="2f39aa712c3db5ad7ecbaca193c56db6740f3923e0bfb049356a5ab9f0dadab6"
BK="${BKBASE:-/root/inlight_backups_weekly_20261224_v9f}/$(date +%Y%m%d_%H%M%S)"
CHANGED=0

[[ -d "$ROOT/pages/article" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
[[ -f "$ROOT/index.html" ]] || { echo "FAIL_INDEX_MISSING_NOCHANGE $ROOT/index.html"; exit 1; }
CUR_INDEX=$(sha256sum "$ROOT/index.html" | awk '{print $1}')
if [[ "$CUR_INDEX" != "$EXPECT_INDEX" ]]; then
  echo "FAIL_INDEX_SHA_NOCHANGE got=$CUR_INDEX expected=$EXPECT_INDEX"
  exit 1
fi
echo "INDEX_SHA_OK $CUR_INDEX"

[[ -f "$HERE/$TAR" ]] || { echo "FAIL_TAR_MISSING_NOCHANGE $HERE/$TAR"; exit 1; }
echo "$TAR_SHA  $HERE/$TAR" | sha256sum -c - || { echo "FAIL_SHA_NOCHANGE"; exit 1; }
echo "SHA256_OK"

mkdir -p "$BK"
tar -tzf "$HERE/$TAR" | grep -v '/$' > "$BK/files.txt"
n=$(wc -l < "$BK/files.txt"); echo "OVERLAY_FILES n=$n"
: > "$BK/added.txt"
while IFS= read -r f; do
  case "$f" in /*|*..*) echo "FAIL_BAD_PATH_NOCHANGE $f"; exit 1;; esac
  if [[ -e "$ROOT/$f" ]]; then
    mkdir -p "$BK/old/$(dirname "$f")"
    cp -p "$ROOT/$f" "$BK/old/$f"
  else
    echo "$f" >> "$BK/added.txt"
  fi
done < "$BK/files.txt"

{
  echo '#!/bin/bash'
  echo 'set -e'
  printf 'BK=%q\n' "$BK"
  printf 'ROOT=%q\n' "$ROOT"
  echo 'if [ -d "$BK/old" ]; then (cd "$BK/old" && find . -type f -print0 | while IFS= read -r -d "" f; do mkdir -p "$ROOT/$(dirname "$f")"; cp -p "$f" "$ROOT/$f"; done); fi'
  echo 'while IFS= read -r f; do [ -n "$f" ] && rm -f "$ROOT/$f"; done < "$BK/added.txt"'
  echo 'echo ROLLBACK_OK'
} > "$BK/rollback.sh"
chmod +x "$BK/rollback.sh"
echo "BACKUP_OK $BK (new files: $(wc -l < "$BK/added.txt"))"
echo "ROLLBACK_CMD bash $BK/rollback.sh"

rollback_and_exit() {
  echo "FAIL_ROLLING_BACK $1"
  bash "$BK/rollback.sh" || echo "ROLLBACK_FAILED"
  echo "FAIL $1 ROLLBACK_CMD bash $BK/rollback.sh"
  exit 1
}

on_signal() {
  if [[ "$CHANGED" -eq 1 ]]; then
    echo "FAIL_INTERRUPTED_ROLLING_BACK"
    bash "$BK/rollback.sh" || echo "ROLLBACK_FAILED"
    echo "FAIL interrupted ROLLBACK_CMD bash $BK/rollback.sh"
  else
    echo "FAIL_INTERRUPTED_NOCHANGE ROLLBACK_CMD bash $BK/rollback.sh"
  fi
  exit 1
}
trap on_signal INT TERM HUP

CHANGED=1
tar -xzf "$HERE/$TAR" -C "$ROOT" --no-same-owner || rollback_and_exit extract
while IFS= read -r f; do chmod 644 "$ROOT/$f"; done < "$BK/files.txt"

tmp=$(mktemp -d)
tar -xzf "$HERE/$TAR" -C "$tmp"
bad=0
while IFS= read -r f; do
  cmp -s "$tmp/$f" "$ROOT/$f" || { echo "VERIFY_DIFF $f"; bad=1; }
done < "$BK/files.txt"
rm -rf "$tmp"
if [[ $bad -ne 0 ]]; then rollback_and_exit verify; fi
echo "VERIFY_FILES_OK"

allok=1
for p in index.html \
         pages/article/w-20261224-7c3a91d0.html \
         pages/article/w-20261224-4b8e2f16.html \
         pages/article/w-20261224-9d1c6a05.html \
         pages/article/deal-amgen-souffle-sirna.html \
         pages/article/deal-bayer-ribo-heart-sirna.html \
         pages/article/fda-ianalumab-galleri-approvals.html \
         pages/article/milvexian-librexia-stroke.html; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$SITE/$p?nc=$RANDOM$$" || true)
  echo "LIVE $code $p"
  [[ "$code" == "200" ]] || allok=0
done

curl -s --max-time 20 "$SITE/?nc=$RANDOM" -o "$BK/live_home.html" || true
[ -f "$BK/live_home.html" ] || : > "$BK/live_home.html"
if grep -q '抗耗竭 TCR-T' "$BK/live_home.html" && grep -q 'Soufflé' "$BK/live_home.html"; then
  echo "LIVE_HOME_HEROES_OK"
else
  echo "LIVE_HOME_HEROES_MISSING"
  allok=0
fi

for p in pages/article/w-20261224-7c3a91d0.html pages/article/deal-amgen-souffle-sirna.html pages/article/fda-ianalumab-galleri-approvals.html pages/article/milvexian-librexia-stroke.html; do
  curl -s --max-time 20 "$SITE/$p?nc=$RANDOM" -o "$BK/chk.html" || true
  [ -f "$BK/chk.html" ] || : > "$BK/chk.html"
  if grep -qF '待确认' "$BK/chk.html"; then echo "LIVE_PLACEHOLDER $p"; allok=0; else echo "LIVE_CLEAN $p"; fi
done

if [[ $allok -eq 1 ]]; then
  trap - INT TERM HUP
  echo "DEPLOY_OK ROOT=$ROOT BACKUP=$BK"
  echo "ROLLBACK_CMD bash $BK/rollback.sh"
else
  rollback_and_exit live_check
fi
