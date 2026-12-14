#!/usr/bin/env bash
# InLightBio CN deploy - 2026-12-14 homepage hero fix (pattern: deploy_cn_20261214_newco_p8.sh)
# Replaces ONLY pages index.html so the two "本周头条" hero blocks point to this week's features:
#   学术 -> BAP1 (w-20261214-e84058fe), 产业 -> 信达xRani (deal-innovent-rani-picankibart).
# New index.html comes from public repo jhuang7908/inlightbio-en at ASSET_PIN (deploy/overlays/hero_fix_20261214/).
# Safety: root from nginx vhost; live index.html must equal known pre-change version (else abort, no change);
# download sha256-checked; index.html backed up first; after install, installed file and live site must match, else restore.
# Touches ONLY index.html. No other deletes, no nginx change.
set -uo pipefail
ASSET_PIN="${ASSET_PIN:?set ASSET_PIN}"
OVL="deploy/overlays/hero_fix_20261214"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net raw.githubusercontent.com}"
OLD_IDX=a743e17af51ab0cc7dcff570bd676853d6cd09863f9e250152e7db14a3d3da09
NEW_IDX=2f39aa712c3db5ad7ecbaca193c56db6740f3923e0bfb049356a5ab9f0dadab6
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
ROOT_OVERRIDE="${ROOT_OVERRIDE:-}"
BK="${BK:-/root/inlight_backups_20261214_hero_fix}"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261214_hero_fix}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
sha(){ sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
url_for(){ if [[ "$1" == "raw.githubusercontent.com" ]]; then echo "https://raw.githubusercontent.com/jhuang7908/inlightbio-en/$ASSET_PIN/$OVL/$2"; else echo "https://$1/gh/jhuang7908/inlightbio-en@$ASSET_PIN/$OVL/$2"; fi; }
[[ ${#ASSET_PIN} -eq 40 ]] || { echo "FAIL_PIN_NOCHANGE"; exit 1; }
if [[ -n "$ROOT_OVERRIDE" ]]; then R="$ROOT_OVERRIDE"; else R=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';'); fi
IDX="$R/index.html"
[[ -n "$R" && -f "$IDX" ]] || { echo "FAIL_ROOT_NOCHANGE root=$R"; exit 1; }
echo "ROOT=$R"
if [[ "$(sha "$IDX")" == "$NEW_IDX" ]]; then echo "ALREADY_DEPLOYED_NOCHANGE ROOT=$R"; exit 0; fi
[[ "$(sha "$IDX")" == "$OLD_IDX" ]] || { echo "FAIL_LIVE_INDEX_DRIFT_NOCHANGE live=$(sha "$IDX")"; exit 1; }
[[ ! -e "$BK" ]] || { echo "FAIL_BACKUP_EXISTS_NOCHANGE $BK"; exit 1; }
mkdir -p "$CACHE_DIR" || { echo "FAIL_CACHE_NOCHANGE"; exit 1; }
fetch(){ local name="$1" want="$2" h u; for h in $MIRRORS; do u=$(url_for "$h" "$name"); rm -f "$CACHE_DIR/$name.part"; if curl -fsSL --retry 2 --connect-timeout 15 --max-time 120 -o "$CACHE_DIR/$name.part" "$u" && [[ "$(sha "$CACHE_DIR/$name.part")" == "$want" ]]; then mv -f "$CACHE_DIR/$name.part" "$CACHE_DIR/$name"; echo "DOWNLOAD_OK $name via $h"; return 0; fi; done; return 1; }
fetch index.html "$NEW_IDX" || { echo "FAIL_DOWNLOAD_NOCHANGE"; exit 1; }
mkdir -p "$BK" && chmod 700 "$BK" && cp -p "$IDX" "$BK/index.html" || { echo "FAIL_BACKUP_NOCHANGE"; exit 1; }
[[ "$(sha "$BK/index.html")" == "$OLD_IDX" ]] || { echo "FAIL_BACKUP_SHA_NOCHANGE"; exit 1; }
echo "BACKUP_OK $BK"
undo(){ cp -p "$BK/index.html" "$IDX"; rm -f "$IDX.new"; echo "RESTORED_FROM_BACKUP $BK"; }
inst(){ local src="$1" dst="$2" ref="$3"; cp "$src" "$dst.new" && chmod --reference="$ref" "$dst.new" && { chown --reference="$ref" "$dst.new" 2>/dev/null || true; } && mv -f "$dst.new" "$dst"; }
inst "$CACHE_DIR/index.html" "$IDX" "$BK/index.html" || { undo; echo "FAIL_COPY_RESTORED"; exit 1; }
[[ "$(sha "$IDX")" == "$NEW_IDX" ]] || { undo; echo "FAIL_POSTCOPY_SHA_RESTORED"; exit 1; }
echo "POSTCOPY_SHA_OK"
lv(){ curl -s --retry 3 "$SITE_ORIGIN/$1?nc=$RANDOM$$" | sha256sum | awk '{print $1}'; }
if [[ "$(lv index.html)" == "$NEW_IDX" ]]; then echo "DEPLOY_OK ROOT=$R BACKUP=$BK"; else undo; echo "FAIL_LIVE_VERIFY_RESTORED"; exit 1; fi
echo "ROLLBACK: cp -p $BK/index.html $IDX"
