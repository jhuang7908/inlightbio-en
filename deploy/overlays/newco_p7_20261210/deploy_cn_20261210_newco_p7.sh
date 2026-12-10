#!/usr/bin/env bash
# InLightBio CN deploy NewCo Part 7 - 2026-12-10 (pattern: deploy_cn_20261202_newco_p6_charts_v3.sh)
# Installs NEW pages/newco-part7.html + 3 NEW images img/newco-report/p7/*_cn_v1.png, and replaces
# pages/newco-report.html (第7期 阅读全文 link) and pages/newco-part6.html (series list line) with byte-exact
# copies from therasik-inlight main 189a787 (PR #168). Files come from public repo jhuang7908/inlightbio-en at ASSET_PIN
# (deploy/overlays/newco_p7_20261210/). Safety: root from nginx vhost; live report/part6 pages must equal the known
# pre-change versions and part7 page + p7 images must not exist (else abort, no change); downloads sha256-checked;
# both edited pages backed up first; after install, installed files and what the live site serves must match, else restore.
# Touches ONLY these 6 paths. No other deletes, no nginx change.
set -uo pipefail
ASSET_PIN="${ASSET_PIN:?set ASSET_PIN}"
OVL="deploy/overlays/newco_p7_20261210"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net raw.githubusercontent.com}"
OLD_RPT=6c7e62b49679fe10419914052908923356ab148864c0d1509031a456cfc8d817
NEW_RPT=3e1d5f8b434b6f733fe63d225f134a26c085290907676d58bbae6743a36a5f6e
OLD_P6=cef3f5947b486cbc9f9544922a798d0bc227426654f6b7aad5d3c5e92e0d1319
NEW_P6=fed3a6eef1108277b20fc985bb6f77d1eead0ffc58137b1b1ffc824a4654cf38
NEW_P7=e64def22cc3f38ddf71ef9b6e25f5d40bb36413d5b32ac42eaa01091c145a6c4
IMG1=01_quickread_cn_v1.png;    NEW_IMG1=ca203921a4b511026a7c22d91a941d580275d9d4fa433952269657a9a17f9d04
IMG2=02_raw_median_cn_v1.png;   NEW_IMG2=67d35357e87a33dc10d70e4fa4b0c2c613995cfa5f652708734570a9551677e3
IMG3=03_within_buyer_cn_v1.png; NEW_IMG3=d8be51ee8543ba94f7ddafb528fa06eca98e1a622fc6784146a22ce425ddcd97
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
ROOT_OVERRIDE="${ROOT_OVERRIDE:-}"
BK="${BK:-/root/inlight_backups_20261210_newco_p7}"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261210_newco_p7}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
sha(){ sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
url_for(){ if [[ "$1" == "raw.githubusercontent.com" ]]; then echo "https://raw.githubusercontent.com/jhuang7908/inlightbio-en/$ASSET_PIN/$OVL/$2"; else echo "https://$1/gh/jhuang7908/inlightbio-en@$ASSET_PIN/$OVL/$2"; fi; }
[[ ${#ASSET_PIN} -eq 40 ]] || { echo "FAIL_PIN_NOCHANGE"; exit 1; }
if [[ -n "$ROOT_OVERRIDE" ]]; then R="$ROOT_OVERRIDE"; else R=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';'); fi
RPT="$R/pages/newco-report.html"; P6="$R/pages/newco-part6.html"; P7="$R/pages/newco-part7.html"; IP6="$R/img/newco-report/p6"; IDIR="$R/img/newco-report/p7"
[[ -n "$R" && -f "$RPT" && -f "$P6" && -d "$IP6" ]] || { echo "FAIL_ROOT_NOCHANGE root=$R"; exit 1; }
echo "ROOT=$R"
if [[ "$(sha "$RPT")" == "$NEW_RPT" && "$(sha "$P6")" == "$NEW_P6" && "$(sha "$P7")" == "$NEW_P7" && "$(sha "$IDIR/$IMG1")" == "$NEW_IMG1" && "$(sha "$IDIR/$IMG2")" == "$NEW_IMG2" && "$(sha "$IDIR/$IMG3")" == "$NEW_IMG3" ]]; then echo "ALREADY_DEPLOYED_NOCHANGE ROOT=$R"; exit 0; fi
[[ "$(sha "$RPT")" == "$OLD_RPT" ]] || { echo "FAIL_LIVE_REPORT_DRIFT_NOCHANGE"; exit 1; }
[[ "$(sha "$P6")" == "$OLD_P6" ]] || { echo "FAIL_LIVE_PART6_DRIFT_NOCHANGE"; exit 1; }
[[ ! -e "$P7" && ! -e "$IDIR" ]] || { echo "FAIL_TARGET_EXISTS_NOCHANGE newco-part7.html or img/newco-report/p7 already exists"; exit 1; }
[[ ! -e "$BK" ]] || { echo "FAIL_BACKUP_EXISTS_NOCHANGE $BK"; exit 1; }
mkdir -p "$CACHE_DIR" || { echo "FAIL_CACHE_NOCHANGE"; exit 1; }
fetch(){ local name="$1" want="$2" h u; for h in $MIRRORS; do u=$(url_for "$h" "$name"); rm -f "$CACHE_DIR/$name.part"; if curl -fsSL --retry 2 --connect-timeout 15 --max-time 120 -o "$CACHE_DIR/$name.part" "$u" && [[ "$(sha "$CACHE_DIR/$name.part")" == "$want" ]]; then mv -f "$CACHE_DIR/$name.part" "$CACHE_DIR/$name"; echo "DOWNLOAD_OK $name via $h"; return 0; fi; done; return 1; }
fetch newco-report.html "$NEW_RPT" && fetch newco-part6.html "$NEW_P6" && fetch newco-part7.html "$NEW_P7" && fetch "$IMG1" "$NEW_IMG1" && fetch "$IMG2" "$NEW_IMG2" && fetch "$IMG3" "$NEW_IMG3" || { echo "FAIL_DOWNLOAD_NOCHANGE"; exit 1; }
mkdir -p "$BK" && chmod 700 "$BK" && cp -p "$RPT" "$BK/newco-report.html" && cp -p "$P6" "$BK/newco-part6.html" || { echo "FAIL_BACKUP_NOCHANGE"; exit 1; }
[[ "$(sha "$BK/newco-report.html")" == "$OLD_RPT" && "$(sha "$BK/newco-part6.html")" == "$OLD_P6" ]] || { echo "FAIL_BACKUP_SHA_NOCHANGE"; exit 1; }
echo "BACKUP_OK $BK"
undo(){ cp -p "$BK/newco-report.html" "$RPT"; cp -p "$BK/newco-part6.html" "$P6"; rm -f "$P7" "$P7.new" "$RPT.new" "$P6.new" "$IDIR/$IMG1" "$IDIR/$IMG2" "$IDIR/$IMG3" "$IDIR"/*.new; rmdir "$IDIR" 2>/dev/null; echo "RESTORED_FROM_BACKUP $BK"; }
inst(){ local src="$1" dst="$2" ref="$3"; cp "$src" "$dst.new" && chmod --reference="$ref" "$dst.new" && { chown --reference="$ref" "$dst.new" 2>/dev/null || true; } && mv -f "$dst.new" "$dst"; }
mkdir "$IDIR" && chmod --reference="$IP6" "$IDIR" && { chown --reference="$IP6" "$IDIR" 2>/dev/null || true; } || { undo; echo "FAIL_MKDIR_RESTORED"; exit 1; }
iref="$IP6/$(ls "$IP6" | head -1)"
inst "$CACHE_DIR/$IMG1" "$IDIR/$IMG1" "$iref" && inst "$CACHE_DIR/$IMG2" "$IDIR/$IMG2" "$iref" && inst "$CACHE_DIR/$IMG3" "$IDIR/$IMG3" "$iref" \
 && inst "$CACHE_DIR/newco-part7.html" "$P7" "$BK/newco-part6.html" && inst "$CACHE_DIR/newco-part6.html" "$P6" "$BK/newco-part6.html" && inst "$CACHE_DIR/newco-report.html" "$RPT" "$BK/newco-report.html" || { undo; echo "FAIL_COPY_RESTORED"; exit 1; }
if [[ "$(sha "$RPT")" != "$NEW_RPT" || "$(sha "$P6")" != "$NEW_P6" || "$(sha "$P7")" != "$NEW_P7" || "$(sha "$IDIR/$IMG1")" != "$NEW_IMG1" || "$(sha "$IDIR/$IMG2")" != "$NEW_IMG2" || "$(sha "$IDIR/$IMG3")" != "$NEW_IMG3" ]]; then undo; echo "FAIL_POSTCOPY_SHA_RESTORED"; exit 1; fi
echo "POSTCOPY_SHA_OK"
lv(){ curl -s --retry 3 "$SITE_ORIGIN/$1" | sha256sum | awk '{print $1}'; }
if [[ "$(lv pages/newco-report.html)" == "$NEW_RPT" && "$(lv pages/newco-part6.html)" == "$NEW_P6" && "$(lv pages/newco-part7.html)" == "$NEW_P7" && "$(lv img/newco-report/p7/$IMG1)" == "$NEW_IMG1" && "$(lv img/newco-report/p7/$IMG2)" == "$NEW_IMG2" && "$(lv img/newco-report/p7/$IMG3)" == "$NEW_IMG3" ]]; then echo "DEPLOY_OK ROOT=$R BACKUP=$BK"; else undo; echo "FAIL_LIVE_VERIFY_RESTORED"; exit 1; fi
echo "ROLLBACK: cp -p $BK/newco-report.html $RPT && cp -p $BK/newco-part6.html $P6 && rm -f $P7 $IDIR/*.png && rmdir $IDIR"
