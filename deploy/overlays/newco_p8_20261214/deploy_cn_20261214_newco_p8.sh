#!/usr/bin/env bash
# InLightBio CN deploy NewCo Part 8 - 2026-12-14 (pattern: deploy_cn_20261210_newco_p7.sh)
# Installs NEW pages/newco-part8.html + 3 NEW images img/newco-report/p8/*_cn.png, and replaces
# pages/newco-report.html (第8期 阅读全文 link) and pages/newco-part7.html (series list line) with byte-exact
# copies from therasik-inlight main 14680f7 (PR #181). Files come from public repo jhuang7908/inlightbio-en at ASSET_PIN
# (deploy/overlays/newco_p8_20261214/). Safety: root from nginx vhost; live report/part7 pages must equal the known
# pre-change versions and part8 page + p8 images must not exist (else abort, no change); downloads sha256-checked;
# both edited pages backed up first; after install, installed files and what the live site serves must match, else restore.
# Touches ONLY these 6 paths. No other deletes, no nginx change.
set -uo pipefail
ASSET_PIN="${ASSET_PIN:?set ASSET_PIN}"
OVL="deploy/overlays/newco_p8_20261214"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net raw.githubusercontent.com}"
OLD_RPT=3e1d5f8b434b6f733fe63d225f134a26c085290907676d58bbae6743a36a5f6e
NEW_RPT=275c796d0322836819cff34ed1ccbf54d9d4925e0bcf3804a4b572ffd494fce2
OLD_P7=e64def22cc3f38ddf71ef9b6e25f5d40bb36413d5b32ac42eaa01091c145a6c4
NEW_P7=23a07190ce438614c4be6077ef49458310a8a81cbdd5d0926f394da78e7aa4bb
NEW_P8=e0d7bdc18ccd356bafc610d80324c1540fa5ef370d68b66e5003565235d01343
IMG1=01_quickread_cn.png;    NEW_IMG1=2cf329b768a5226f456d1bcfa0c1e1b46a8daa053aba59c979a9792728c13ae8
IMG2=02_global_trend_cn.png; NEW_IMG2=898513c7208912ad76958058c1b5230417dbb7192f322f105ea2cbd8340909e8
IMG3=03_definitions_cn.png;  NEW_IMG3=acad0a8383bbe0e1be24b962affbeee0c551d9489aa08927b8ec1c7ad1b97553
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
ROOT_OVERRIDE="${ROOT_OVERRIDE:-}"
BK="${BK:-/root/inlight_backups_20261214_newco_p8}"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261214_newco_p8}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
sha(){ sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
url_for(){ if [[ "$1" == "raw.githubusercontent.com" ]]; then echo "https://raw.githubusercontent.com/jhuang7908/inlightbio-en/$ASSET_PIN/$OVL/$2"; else echo "https://$1/gh/jhuang7908/inlightbio-en@$ASSET_PIN/$OVL/$2"; fi; }
[[ ${#ASSET_PIN} -eq 40 ]] || { echo "FAIL_PIN_NOCHANGE"; exit 1; }
if [[ -n "$ROOT_OVERRIDE" ]]; then R="$ROOT_OVERRIDE"; else R=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';'); fi
RPT="$R/pages/newco-report.html"; P7="$R/pages/newco-part7.html"; P8="$R/pages/newco-part8.html"; IP7="$R/img/newco-report/p7"; IDIR="$R/img/newco-report/p8"
[[ -n "$R" && -f "$RPT" && -f "$P7" && -d "$IP7" ]] || { echo "FAIL_ROOT_NOCHANGE root=$R"; exit 1; }
echo "ROOT=$R"
if [[ "$(sha "$RPT")" == "$NEW_RPT" && "$(sha "$P7")" == "$NEW_P7" && "$(sha "$P8")" == "$NEW_P8" && "$(sha "$IDIR/$IMG1")" == "$NEW_IMG1" && "$(sha "$IDIR/$IMG2")" == "$NEW_IMG2" && "$(sha "$IDIR/$IMG3")" == "$NEW_IMG3" ]]; then echo "ALREADY_DEPLOYED_NOCHANGE ROOT=$R"; exit 0; fi
[[ "$(sha "$RPT")" == "$OLD_RPT" ]] || { echo "FAIL_LIVE_REPORT_DRIFT_NOCHANGE"; exit 1; }
[[ "$(sha "$P7")" == "$OLD_P7" ]] || { echo "FAIL_LIVE_PART7_DRIFT_NOCHANGE"; exit 1; }
[[ ! -e "$P8" && ! -e "$IDIR" ]] || { echo "FAIL_TARGET_EXISTS_NOCHANGE newco-part8.html or img/newco-report/p8 already exists"; exit 1; }
[[ ! -e "$BK" ]] || { echo "FAIL_BACKUP_EXISTS_NOCHANGE $BK"; exit 1; }
mkdir -p "$CACHE_DIR" || { echo "FAIL_CACHE_NOCHANGE"; exit 1; }
fetch(){ local name="$1" want="$2" h u; for h in $MIRRORS; do u=$(url_for "$h" "$name"); rm -f "$CACHE_DIR/$name.part"; if curl -fsSL --retry 2 --connect-timeout 15 --max-time 120 -o "$CACHE_DIR/$name.part" "$u" && [[ "$(sha "$CACHE_DIR/$name.part")" == "$want" ]]; then mv -f "$CACHE_DIR/$name.part" "$CACHE_DIR/$name"; echo "DOWNLOAD_OK $name via $h"; return 0; fi; done; return 1; }
fetch newco-report.html "$NEW_RPT" && fetch newco-part7.html "$NEW_P7" && fetch newco-part8.html "$NEW_P8" && fetch "$IMG1" "$NEW_IMG1" && fetch "$IMG2" "$NEW_IMG2" && fetch "$IMG3" "$NEW_IMG3" || { echo "FAIL_DOWNLOAD_NOCHANGE"; exit 1; }
mkdir -p "$BK" && chmod 700 "$BK" && cp -p "$RPT" "$BK/newco-report.html" && cp -p "$P7" "$BK/newco-part7.html" || { echo "FAIL_BACKUP_NOCHANGE"; exit 1; }
[[ "$(sha "$BK/newco-report.html")" == "$OLD_RPT" && "$(sha "$BK/newco-part7.html")" == "$OLD_P7" ]] || { echo "FAIL_BACKUP_SHA_NOCHANGE"; exit 1; }
echo "BACKUP_OK $BK"
undo(){ cp -p "$BK/newco-report.html" "$RPT"; cp -p "$BK/newco-part7.html" "$P7"; rm -f "$P8" "$P8.new" "$RPT.new" "$P7.new" "$IDIR/$IMG1" "$IDIR/$IMG2" "$IDIR/$IMG3" "$IDIR"/*.new; rmdir "$IDIR" 2>/dev/null; echo "RESTORED_FROM_BACKUP $BK"; }
inst(){ local src="$1" dst="$2" ref="$3"; cp "$src" "$dst.new" && chmod --reference="$ref" "$dst.new" && { chown --reference="$ref" "$dst.new" 2>/dev/null || true; } && mv -f "$dst.new" "$dst"; }
mkdir "$IDIR" && chmod --reference="$IP7" "$IDIR" && { chown --reference="$IP7" "$IDIR" 2>/dev/null || true; } || { undo; echo "FAIL_MKDIR_RESTORED"; exit 1; }
iref="$IP7/$(ls "$IP7" | head -1)"
inst "$CACHE_DIR/$IMG1" "$IDIR/$IMG1" "$iref" && inst "$CACHE_DIR/$IMG2" "$IDIR/$IMG2" "$iref" && inst "$CACHE_DIR/$IMG3" "$IDIR/$IMG3" "$iref" \
 && inst "$CACHE_DIR/newco-part8.html" "$P8" "$BK/newco-part7.html" && inst "$CACHE_DIR/newco-part7.html" "$P7" "$BK/newco-part7.html" && inst "$CACHE_DIR/newco-report.html" "$RPT" "$BK/newco-report.html" || { undo; echo "FAIL_COPY_RESTORED"; exit 1; }
if [[ "$(sha "$RPT")" != "$NEW_RPT" || "$(sha "$P7")" != "$NEW_P7" || "$(sha "$P8")" != "$NEW_P8" || "$(sha "$IDIR/$IMG1")" != "$NEW_IMG1" || "$(sha "$IDIR/$IMG2")" != "$NEW_IMG2" || "$(sha "$IDIR/$IMG3")" != "$NEW_IMG3" ]]; then undo; echo "FAIL_POSTCOPY_SHA_RESTORED"; exit 1; fi
echo "POSTCOPY_SHA_OK"
lv(){ curl -s --retry 3 "$SITE_ORIGIN/$1" | sha256sum | awk '{print $1}'; }
if [[ "$(lv pages/newco-report.html)" == "$NEW_RPT" && "$(lv pages/newco-part7.html)" == "$NEW_P7" && "$(lv pages/newco-part8.html)" == "$NEW_P8" && "$(lv img/newco-report/p8/$IMG1)" == "$NEW_IMG1" && "$(lv img/newco-report/p8/$IMG2)" == "$NEW_IMG2" && "$(lv img/newco-report/p8/$IMG3)" == "$NEW_IMG3" ]]; then echo "DEPLOY_OK ROOT=$R BACKUP=$BK"; else undo; echo "FAIL_LIVE_VERIFY_RESTORED"; exit 1; fi
echo "ROLLBACK: cp -p $BK/newco-report.html $RPT && cp -p $BK/newco-part7.html $P7 && rm -f $P8 $IDIR/*.png && rmdir $IDIR"
