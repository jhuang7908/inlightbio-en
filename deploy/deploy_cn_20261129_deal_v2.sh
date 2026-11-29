#!/usr/bin/env bash
# InLightBio CN deploy deal_v2 - 2026-11-29
# Publishes the deeper cobalt deal_74 v2 cover on inlightbio.cn.
# Web-only: stages a FRESH release root = copy of the live root
#   /www/wwwroot/inlightbio_cn_rel_20261128_b3120d04_search_v1
# then overlays 5 files from CN PR #158 / main d4ba17bd:
#   3 replaced (index.html, content/weekly_deals.js, pages/article/deals-weekly-20261128.html)
#   2 new (deal_74_20261128_v2.png and _web.webp).
# Leaves deal_74 v1 files, feed.xml, sitemap.xml, content/search_index.json,
# baidu_verify_*.html, and the Baidu hm.js snippet untouched.
# Does not change nginx locations, SSL, ACME, or APIs. The only nginx edit is the
# existing one-line `root` switch used by prior CN deploys. Deletes nothing.
# Approved by Jing (via parent): "上". CN PR #158 merged as d4ba17bd.
set -euo pipefail

ASSET_PIN="${ASSET_PIN:-__ASSET_PIN__}"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net}"
URL_BASE_FMT="${URL_BASE_FMT:-https://%s/gh/jhuang7908/inlightbio-en@%s}"
OVL="deploy/overlays/deal74_v2"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261129_deal_v2}"
HM_SNIPPET="hm.js?cae45cbf88c310c773dd8a37087c2f8c"
EXPECTED_OLD_ROOT="${EXPECTED_OLD_ROOT:-/www/wwwroot/inlightbio_cn_rel_20261128_b3120d04_search_v1}"
# kind|dest_rel_in_site_root|new_sha256|live_sha256_or_-|src_name_in_overlay
FILES=(
"R|index.html|198f19b2b0146f560e859541240b61a0fb7dd83862568d70b30182d18664f675|a97c866f92c1d7998c0b5857c3f53c7c564b779364e00a2460fbc96673ef2210|index.html"
"R|content/weekly_deals.js|3c559b2b365ca85f2a0a85b04d43dc910a5550a88a4c616d00f3c5be5f674ee6|2e76ec96376ae45862057b8f5e66943e987580a257bc0ed57318275a3b5c5557|weekly_deals.js"
"R|pages/article/deals-weekly-20261128.html|16ddaa54cc062ee5f03b36219a192ad8d7b486b215f0be0e332a14e08b047eea|67db0658ba55c0ee6120fd37494132d96ce19b8c9e89d2b1ada16046f44826ce|deals-weekly-20261128.html"
"N|img/pal/deals/v11/deal_74_20261128_v2.png|1cd86b59b3c0aba4730efc2b152e25d45b4c0a523e3be79bcbe9f293e0ea31b2|-|deal_74_20261128_v2.png"
"N|img/pal/deals/v11/deal_74_20261128_v2_web.webp|80604b3a12dad6a8de64aadc8ad7b5d5c7d4aa9f6665c5468da2aa080e25392a|-|deal_74_20261128_v2_web.webp"
)
NFILES=${#FILES[@]}
# canaries that must stay byte-identical: path|sha256
CANARIES=(
"feed.xml|a9ed23e1d035cf0a516cde094420f82687d35cfbb9d5d37896598ad72fc05be0"
"sitemap.xml|da8f0b54e0f915cc13c642fe95d07da154e266b0e883d6fd23d36469a83e39bb"
"content/search_index.json|38d9f4ef569aaa2c9b54712dd2fc7d974f859ff486a7d222079b131fe015a49b"
"baidu_verify_codeva-fB644TPSdv.html|4884b270309b0b80ab8a13fdfcd691a536bef6e2f88b395621702b12153cc24a"
"img/pal/deals/v11/deal_74_20261128_v1.png|bea491d2497024cad4d09d2c1ea17d98aa60171c944769847e1d82d207442310"
"img/pal/deals/v11/deal_74_20261128_v1_web.webp|079d44106f7426242d84925eb4e7ab490ce0061d80bbb0d6cded3c9306d0a228"
)
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
NEW_REL_DIR="${NEW_REL_DIR:-/www/wwwroot/inlightbio_cn_rel_20261129_d4ba17b_deal_v2}"
BACKUP_BASE="${BACKUP_BASE:-/root/inlight_backups_20261129_deal_v2}"
LOG="${LOG:-/var/log/inlightbio_cn_deploy_20261129_deal_v2.log}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
ALLOW_NON_ROOT="${ALLOW_NON_ROOT:-}"

curl_resolve=(); [[ -n "${CURL_RESOLVE:-}" ]] && curl_resolve=(--resolve "$CURL_RESOLVE")
TS=$(date '+%Y%m%d_%H%M%S')
CURRENT_ROOT=""; BACKUP_CONF=""; WEB_TOUCHED=0; CACHED_OK=0; CACHED_SKIP=0; CACHED_GOT=0
summary() { echo "$1 NEW_ROOT=$NEW_REL_DIR OLD_ROOT=${CURRENT_ROOT:-?} VHOST_BACKUP=${BACKUP_CONF:-none} LOG=$LOG"; }
abort() { echo "ERR: $1" | tee -a "$LOG"; summary "FAIL_$2_NOCHANGE" | tee -a "$LOG"; exit 1; }

TMPD=$(mktemp -d); trap 'rm -rf "$TMPD"' EXIT
IFS=' ' read -r -a MIRROR_ARR <<< "$MIRRORS"
sha() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
park() { local src="$1" name="$2" dst; mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"; dst="$BACKUP_BASE/$name"; [[ -e "$dst" ]] && dst="$dst.$TS"; [[ -e "$dst" ]] && dst="$dst.$$"; mv "$src" "$dst" && echo "$dst"; }

echo "START deal_v2 $TS pin=$ASSET_PIN (3 replaced + 2 new; v1/feed/sitemap/search_index/baidu untouched; nginx locations untouched)" | tee -a "$LOG"
[[ $EUID -eq 0 || "$ALLOW_NON_ROOT" == "1" ]] || abort "must run as root" ROOT
[[ -f "$VHOST_CONF" ]] || abort "vhost missing" VHOST
[[ -n "$ASSET_PIN" && "$ASSET_PIN" != "__ASSET_PIN__" ]] || abort "ASSET_PIN is not set" PIN
NT=$(nginx -t 2>&1); NRC=$?
if [[ $NRC -ne 0 ]]; then echo "$NT"; abort "nginx -t fails before any change" PRE_NGINX; fi
echo "PRE_NGINX_T_OK" | tee -a "$LOG"

CURRENT_ROOT=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';')
[[ -n "$CURRENT_ROOT" && -d "$CURRENT_ROOT" ]] || abort "cannot detect live root from $VHOST_CONF ($CURRENT_ROOT)" LIVEROOT
NROOTS=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | awk '{print $2}' | tr -d ';' | sort -u | wc -l)
[[ "$NROOTS" == "1" ]] || abort "vhost has $NROOTS distinct root values; expected 1" LIVEROOT
if [[ "$CURRENT_ROOT" != "$EXPECTED_OLD_ROOT" ]]; then
  abort "live root is $CURRENT_ROOT, expected $EXPECTED_OLD_ROOT (set EXPECTED_OLD_ROOT to override after checking)" LIVEROOT
fi
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  if [[ "$kind" == "R" ]]; then
    [[ "$(sha "$CURRENT_ROOT/$dest")" == "$lsha" ]] || abort "live $dest is not the expected $lsha" DRIFT
  else
    [[ ! -e "$CURRENT_ROOT/$dest" ]] || abort "live already has $dest; refusing to overwrite" DRIFT
  fi
done
for c in "${CANARIES[@]}"; do IFS='|' read -r p s <<< "$c"; [[ "$(sha "$CURRENT_ROOT/$p")" == "$s" ]] || abort "live $p drifted" DRIFT; done
[[ ! -e "$NEW_REL_DIR" ]] || abort "new root $NEW_REL_DIR already exists; refusing to reuse/overwrite (set NEW_REL_DIR to a new name)" NEWROOT_EXISTS
grep -qF "$NEW_REL_DIR" "$VHOST_CONF" && abort "vhost already references the new root" NEWROOT_EXISTS
mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  [[ "$kind" == "R" ]] && { cp -a "$CURRENT_ROOT/$dest" "$BACKUP_BASE/$(echo "$dest" | tr '/' '_').live.$lsha.$TS" || abort "backup of live $dest failed" BACKUP; }
done
echo "PRE_OK OLD_ROOT=$CURRENT_ROOT BACKUP_BASE=$BACKUP_BASE" | tee -a "$LOG"

fetch_one() {
  local rel="$1" exp="$2" dest="$CACHE_DIR/$3" part="$CACHE_DIR/$3.part" host url round
  mkdir -p "$(dirname "$dest")"
  if [[ "$(sha "$dest")" == "$exp" ]]; then echo "CACHED $rel" | tee -a "$LOG"; CACHED_SKIP=$((CACHED_SKIP+1)); CACHED_OK=$((CACHED_OK+1)); return 0; fi
  for round in 1 2 3; do
    for host in "${MIRROR_ARR[@]}"; do
      url="$(printf "$URL_BASE_FMT" "$host" "$ASSET_PIN")/$rel"; rm -f "$part"
      if curl --retry 3 --retry-delay 2 --connect-timeout 10 --max-time 180 -fsSL "$url" -o "$part"; then
        if [[ "$(sha "$part")" == "$exp" ]]; then mv -f "$part" "$dest"; echo "GOT $rel mirror=$host" | tee -a "$LOG"; CACHED_GOT=$((CACHED_GOT+1)); CACHED_OK=$((CACHED_OK+1)); return 0; fi
        echo "WARN: sha256 mismatch from $host for $rel (round $round)" | tee -a "$LOG"
      else echo "WARN: curl failed $host for $rel (round $round)" | tee -a "$LOG"; fi
      rm -f "$part"
    done
    sleep 5
  done
  return 1
}

mkdir -p "$CACHE_DIR" || abort "cannot create cache dir" DOWNLOAD
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  fetch_one "$OVL/$src" "$nsha" "$src" || abort "download failed: $OVL/$src" DOWNLOAD
done
[[ "$CACHED_OK" -eq "$NFILES" ]] || abort "cache count $CACHED_OK/$NFILES" DOWNLOAD
echo "DOWNLOAD_OK CACHED=${CACHED_SKIP}/$NFILES GOT=${CACHED_GOT}/$NFILES" | tee -a "$LOG"

cp -a "$CURRENT_ROOT" "$NEW_REL_DIR" || abort "copy web root failed" COPY
if [[ -e "$NEW_REL_DIR/rollback.sh" ]]; then P=$(park "$NEW_REL_DIR/rollback.sh" "rollback.sh.inherited_from_$(basename "$CURRENT_ROOT").disabled") && chmod 600 "$P" && echo "INHERITED_ROLLBACK_PARKED $P" | tee -a "$LOG"; fi
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  T="$NEW_REL_DIR/$dest"
  if [[ "$kind" == "R" ]]; then
    [[ "$(sha "$T")" == "$lsha" ]] || abort "copied $dest is not the known live version" STAGE
    ref="$CURRENT_ROOT/$dest"
  else
    mkdir -p "$(dirname "$T")"
    # Do not use `ls | head` here: with pipefail it exits 141 when the directory has >1 file.
    if [[ -f "$CURRENT_ROOT/img/pal/deals/v11/deal_74_20261128_v1_web.webp" ]]; then
      ref="$CURRENT_ROOT/img/pal/deals/v11/deal_74_20261128_v1_web.webp"
    elif [[ -f "$CURRENT_ROOT/index.html" ]]; then
      ref="$CURRENT_ROOT/index.html"
    else
      ref="$CURRENT_ROOT/index.html"
    fi
  fi
  cp "$CACHE_DIR/$src" "$TMPD/f" || abort "stage copy $src failed" INSTALL
  chown --reference="$ref" "$TMPD/f" 2>/dev/null || true
  chmod --reference="$ref" "$TMPD/f" 2>/dev/null || chmod 644 "$TMPD/f"
  cat "$TMPD/f" > "$T" || abort "install $dest failed" INSTALL
  [[ "$(sha "$T")" == "$nsha" ]] || abort "staged $dest sha mismatch" STAGE
done

EXPECT_NEW=$(for e in "${FILES[@]}"; do IFS='|' read -r kind dest _ _ _ <<< "$e"; [[ "$kind" == "N" ]] && echo "$dest"; done | sort | tr '\n' ',')
python3 - "$CURRENT_ROOT" "$NEW_REL_DIR" "$EXPECT_NEW" <<'PY' || abort "new root differs from live root beyond the overlay" STAGE_DIFF
import os, sys
old, new, exp = sys.argv[1], sys.argv[2], set(x for x in sys.argv[3].split(',') if x)
def walk(base):
    out=set()
    for root, dirs, files in os.walk(base):
        for fn in files:
            out.add(os.path.relpath(os.path.join(root, fn), base))
    return out
old_set, new_set = walk(old), walk(new)
unexpected=[]
for rel in sorted(new_set-old_set):
    if rel == 'rollback.sh' or rel in exp: continue
    unexpected.append('extra '+rel)
for rel in sorted(exp-(new_set-old_set)): unexpected.append('absent '+rel)
for rel in sorted(old_set-new_set):
    if rel == 'rollback.sh': continue
    unexpected.append('missing '+rel)
if unexpected:
    sys.stderr.write('UNEXPECTED:\n'+'\n'.join(unexpected[:20])+'\n'); sys.exit(1)
sys.exit(0)
PY

I="$NEW_REL_DIR/index.html"
for pat in 'deal_74_20261128_v2_web.webp' "$HM_SNIPPET" 'id="navsearch"' 'id="homefeed"' 'id="week-feature-deals"'; do
  grep -qF "$pat" "$I" || abort "staged homepage missing: $pat" STAGE
done
grep -qF 'deal_74_20261128_v1_web.webp' "$I" && abort "staged homepage still references deal_74 v1 webp" STAGE
grep -qE 'preview-ribbon|此页为未上线预览|勿合并' "$I" && abort "preview text in staged homepage" STAGE
grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && abort "staged homepage still references Google Fonts" STAGE
grep -qF 'deal_74_20261128_v2_web.webp' "$NEW_REL_DIR/pages/article/deals-weekly-20261128.html" || abort "article page missing v2 webp" STAGE
grep -qF '黄菁 (Rocky Huang)' "$NEW_REL_DIR/pages/article/deals-weekly-20261128.html" || abort "article page lacks byline" STAGE
grep -qF 'deal_74_20261128_v2.png' "$NEW_REL_DIR/content/weekly_deals.js" || abort "weekly_deals.js missing v2 png" STAGE
for c in "${CANARIES[@]}"; do IFS='|' read -r p s <<< "$c"; [[ "$(sha "$NEW_REL_DIR/$p")" == "$s" ]] || abort "$p changed in staged root" STAGE; done
echo "STAGE_OK" | tee -a "$LOG"

BACKUP_CONF="${VHOST_CONF}.bak.deal_v2.$TS"
[[ -e "$BACKUP_CONF" ]] && { BACKUP_CONF=""; abort "vhost backup name exists" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_CONF" || { BACKUP_CONF=""; abort "vhost backup failed" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_BASE/inlightbio.cn.conf.bak.deal_v2.$TS" || abort "second vhost backup failed" BACKUP
cat > "$NEW_REL_DIR/rollback.sh" <<RB
#!/usr/bin/env bash
# Roll back 2026-11-29 deal_v2 deploy: web root -> $CURRENT_ROOT. Deletes nothing.
set -uo pipefail
TS=\$(date +%Y%m%d_%H%M%S); V="$VHOST_CONF"
cp -a "\$V" "$BACKUP_BASE/inlightbio.cn.conf.before_rollback.\$TS"
sed -i -E "s#^([[:space:]]*root[[:space:]]+)$NEW_REL_DIR;#\\\\1$CURRENT_ROOT;#" "\$V"
grep -qE "^[[:space:]]*root[[:space:]]+$CURRENT_ROOT;" "\$V" && ! grep -qF "$NEW_REL_DIR" "\$V" || { cp -a "$BACKUP_CONF" "\$V"; echo "vhost restored from backup $BACKUP_CONF"; }
NT=\$(nginx -t 2>&1); RC=\$?; echo "\$NT"
if [[ \$RC -ne 0 ]]; then cp -a "$BACKUP_CONF" "\$V"; NT=\$(nginx -t 2>&1); RC=\$?; echo "retry after full backup restore:"; echo "\$NT"; fi
[[ \$RC -eq 0 ]] || { echo ROLLBACK_FAIL_NGINX_T; exit 1; }
nginx -s reload || { echo ROLLBACK_FAIL_NGINX_RELOAD; exit 1; }
echo "ROLLBACK_OK root -> $CURRENT_ROOT"
RB
chmod 700 "$NEW_REL_DIR/rollback.sh"
[[ "$ALLOW_NON_ROOT" == "1" ]] || chown root:root "$NEW_REL_DIR/rollback.sh"
cp -a "$NEW_REL_DIR/rollback.sh" "$BACKUP_BASE/rollback_deal_v2.sh"
echo "BACKUP_OK VHOST_BACKUP=$BACKUP_CONF ROLLBACK=$NEW_REL_DIR/rollback.sh" | tee -a "$LOG"

web_restore() {
  cp -a "$BACKUP_CONF" "$VHOST_CONF"
  local nt rc; nt=$(nginx -t 2>&1); rc=$?; echo "$nt" | tee -a "$LOG"
  if [[ $rc -eq 0 ]]; then nginx -s reload >>"$LOG" 2>&1; echo "RESTORE_NGINX_T_OK" | tee -a "$LOG"; else echo "RESTORE_NGINX_T_FAIL" | tee -a "$LOG"; fi
}
fail_restored() { echo "ERR: $1" | tee -a "$LOG"; [[ "$WEB_TOUCHED" == "1" ]] && web_restore; summary "FAIL_$2_RESTORED" | tee -a "$LOG"; exit 1; }

WEB_TOUCHED=1
sed -i -E "s#^([[:space:]]*root[[:space:]]+)${CURRENT_ROOT};#\\1${NEW_REL_DIR};#" "$VHOST_CONF"
[[ $(grep -cE "^[[:space:]]*root[[:space:]]+${NEW_REL_DIR};" "$VHOST_CONF") -ge 1 ]] || fail_restored "root switch failed" ROOT_SWITCH
grep -qE "^[[:space:]]*root[[:space:]]+${CURRENT_ROOT};" "$VHOST_CONF" && fail_restored "old root still referenced after switch" ROOT_SWITCH
NT=$(nginx -t 2>&1); NRC=$?; echo "$NT" >>"$LOG"
[[ $NRC -eq 0 ]] || { echo "$NT"; fail_restored "nginx -t failed" NGINX_TEST; }
echo "NGINX_T_OK" | tee -a "$LOG"
nginx -s reload >>"$LOG" 2>&1 || fail_restored "nginx reload failed" NGINX_RELOAD
sleep 1

VT="$TMPD/v.bin"
for e in "${FILES[@]}"; do
  IFS='|' read -r kind dest nsha lsha src <<< "$e"
  path="$dest"; [[ "$dest" == "index.html" ]] && path=""
  ok=0
  for i in 1 2 3 4 5; do
    C=$(curl -s --retry 3 --retry-delay 2 "${curl_resolve[@]}" -o "$VT" -w '%{http_code}' "$SITE_ORIGIN/$path" || true)
    [[ "$C" == "200" && "$(sha "$VT")" == "$nsha" ]] && { ok=1; break; }; sleep 2
  done
  [[ "$ok" == "1" ]] || fail_restored "live /$path HTTP $C sha $(sha "$VT") is not the new file" VERIFY_FILE
done
echo "VERIFY_FILES_OK n=$NFILES" | tee -a "$LOG"
grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && fail_restored "homepage references Google Fonts" VERIFY_NO_GOOGLE_FONTS
for c in "${CANARIES[@]}"; do
  IFS='|' read -r p s <<< "$c"
  C=$(curl -s --retry 3 -o "$TMPD/c" -w '%{http_code}' "${curl_resolve[@]}" "$SITE_ORIGIN/$p" || true)
  [[ "$C" == "200" && "$(sha "$TMPD/c")" == "$s" ]] || fail_restored "$p HTTP $C or sha changed" VERIFY_CANARY
done
echo "VERIFY_CANARIES_OK" | tee -a "$LOG"
summary "DEPLOY_V2_OK" | tee -a "$LOG"
exit 0
