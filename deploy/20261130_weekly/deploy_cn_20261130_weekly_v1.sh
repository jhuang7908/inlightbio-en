#!/usr/bin/env bash
# InLightBio CN deploy weekly_v1 - 2026-11-30
# Publishes 2026-11-30 science/industry leads + NewCo Part 6 (CN).
# Stages a FRESH release root = exact copy of the live root + overlay of the
# merged therasik-inlight commit 99685fff (PR #159). Deletes nothing.
# Does not change nginx locations, SSL, ACME, or APIs. The only nginx edit is
# the existing one-line `root` switch used by prior CN deploys.
# Approved by Jing: 「可以」 (2026-11-30).
set -euo pipefail

ASSET_PIN="${ASSET_PIN:-}"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net testingcf.jsdelivr.net quantil.jsdelivr.net raw.githubusercontent.com}"
URL_BASE_FMT="${URL_BASE_FMT:-}"
OVL="deploy/20261130_weekly"
TAR_NAME="overlay_20261130_weekly_v1.tar.gz"
MAN_NAME="overlay_20261130_weekly_v1.sha256"
TAR_SHA="023618060fc256729ec5dfa9c350c72c5eeabf64156c1a7543a218b60aa04269"
CACHE_DIR="${CACHE_DIR:-/root/inlight_dl_cache_20261130_weekly_v1}"
VHOST_CONF="${VHOST_CONF:-/www/server/panel/vhost/nginx/inlightbio.cn.conf}"
NEW_REL_DIR="${NEW_REL_DIR:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
BACKUP_BASE="${BACKUP_BASE:-/root/inlight_backups_20261130_weekly_v1}"
LOG="${LOG:-/var/log/inlightbio_cn_deploy_20261130_weekly_v1.log}"
SITE_ORIGIN="${SITE_ORIGIN:-https://inlightbio.cn}"
ALLOW_NON_ROOT="${ALLOW_NON_ROOT:-}"
EXPECT_NEW="content/articles/w-20261130-7fdf5a5a.json,content/articles/w-20261130-7fdf5a5a.md,content/articles/w-20261130-93b207d3.json,content/articles/w-20261130-93b207d3.md,content/articles/w-20261130-a46726cd.json,content/articles/w-20261130-a46726cd.md,content/articles/w-20261130-ee5dc1b8.json,content/articles/w-20261130-ee5dc1b8.md,content/weekly/2026-11-30/images/w-20261130-7fdf5a5a_card_20261130_v1.jpg,content/weekly/2026-11-30/images/w-20261130-7fdf5a5a_card_20261130_v1.webp,content/weekly/2026-11-30/images/w-20261130-93b207d3_card_20261130_v1.jpg,content/weekly/2026-11-30/images/w-20261130-93b207d3_card_20261130_v1.webp,content/weekly/2026-11-30/images/w-20261130-a46726cd_card_20261130_v1.jpg,content/weekly/2026-11-30/images/w-20261130-a46726cd_card_20261130_v1.webp,content/weekly/2026-11-30/images/w-20261130-ee5dc1b8_card_20261130_v1.jpg,content/weekly/2026-11-30/images/w-20261130-ee5dc1b8_card_20261130_v1.webp,img/newco-report/p6/01_stage_median_cn_v1.png,img/newco-report/p6/02_buyer_median_cn_v1.png,img/pal/deals/v12/deal_china_inlicensing_20261130_v1.jpg,img/pal/deals/v12/deal_china_inlicensing_20261130_v1.webp,img/pal/deals/v12/deal_nmpa_class1_20261130_v1.jpg,img/pal/deals/v12/deal_nmpa_class1_20261130_v1.webp,img/pal/deals/v12/deal_zhongmou_zm02_20261130_v1.jpg,img/pal/deals/v12/deal_zhongmou_zm02_20261130_v1.webp,img/w-20261130-7fdf5a5a_fig_zh_v1.jpg,img/w-20261130-7fdf5a5a_fig_zh_v1_web.webp,img/w-20261130-93b207d3_fig_zh_v1.jpg,img/w-20261130-93b207d3_fig_zh_v1_web.webp,img/w-20261130-a46726cd_fig_zh_v1.jpg,img/w-20261130-a46726cd_fig_zh_v1_web.webp,img/w-20261130-ee5dc1b8_fig_zh_v1.jpg,img/w-20261130-ee5dc1b8_fig_zh_v1_web.webp,pages/article/china-inlicensing-2026.html,pages/article/nmpa-class1-20261126.html,pages/article/w-20261130-7fdf5a5a.html,pages/article/w-20261130-93b207d3.html,pages/article/w-20261130-a46726cd.html,pages/article/w-20261130-ee5dc1b8.html,pages/article/zhongmou-zm02-license.html,pages/newco-part6.html"

# Live-identical canaries (compared to CURRENT_ROOT at deploy time, not stale hashes).
# Do NOT include pages/newco-report.html — Part 6 directory status changed in this release.
CANARY_PATHS=(
  therasik/index.html
  theramab/index.html
  content/talent/jobs_public.json
  assets/fonts/fonts.css
)

curl_resolve=(); [[ -n "${CURL_RESOLVE:-}" ]] && curl_resolve=(--resolve "$CURL_RESOLVE")
TS=$(date '+%Y%m%d_%H%M%S')
CURRENT_ROOT=""; BACKUP_CONF=""; WEB_TOUCHED=0

mkdir -p "$(dirname "$LOG")" 2>/dev/null || true
touch "$LOG" 2>/dev/null || LOG="/tmp/inlightbio_cn_deploy_20261130_weekly_v1.$TS.log"
summary() { echo "$1 NEW_ROOT=$NEW_REL_DIR OLD_ROOT=${CURRENT_ROOT:-?} VHOST_BACKUP=${BACKUP_CONF:-none} LOG=$LOG"; }
abort() { echo "ERR: $1" | tee -a "$LOG"; summary "FAIL_$2_NOCHANGE" | tee -a "$LOG"; exit 1; }

TMPD=$(mktemp -d); trap 'rm -rf "$TMPD"' EXIT
IFS=' ' read -r -a MIRROR_ARR <<< "$MIRRORS"
sha() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
park() { local src="$1" name="$2" dst; mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"; dst="$BACKUP_BASE/$name"; [[ -e "$dst" ]] && dst="$dst.$TS"; [[ -e "$dst" ]] && dst="$dst.$$"; mv "$src" "$dst" && echo "$dst"; }

url_for() {
  local host="$1" rel="$2"
  if [[ "$host" == "raw.githubusercontent.com" ]]; then
    echo "https://raw.githubusercontent.com/jhuang7908/inlightbio-en/${ASSET_PIN}/${rel}"
  elif [[ -n "$URL_BASE_FMT" ]]; then
    printf "$URL_BASE_FMT" "$host" "$ASSET_PIN"; echo "/$rel"
  else
    echo "https://${host}/gh/jhuang7908/inlightbio-en@${ASSET_PIN}/${rel}"
  fi
}

echo "START weekly_v1 $TS pin=${ASSET_PIN:-UNSET} (overlay $TAR_NAME; nginx locations untouched)" | tee -a "$LOG"
[[ $EUID -eq 0 || "$ALLOW_NON_ROOT" == "1" ]] || abort "must run as root" ROOT
[[ -f "$VHOST_CONF" ]] || abort "vhost missing" VHOST
[[ -n "$ASSET_PIN" ]] || abort "ASSET_PIN is not set" PIN
NT=$(nginx -t 2>&1); NRC=$?
if [[ $NRC -ne 0 ]]; then echo "$NT"; abort "nginx -t fails before any change" PRE_NGINX; fi
echo "PRE_NGINX_T_OK" | tee -a "$LOG"

CURRENT_ROOT=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | head -1 | awk '{print $2}' | tr -d ';')
[[ -n "$CURRENT_ROOT" && -d "$CURRENT_ROOT" ]] || abort "cannot detect live root from $VHOST_CONF ($CURRENT_ROOT)" LIVEROOT
NROOTS=$(grep -E '^\s*root\s+' "$VHOST_CONF" | grep -v '#' | awk '{print $2}' | tr -d ';' | sort -u | wc -l)
[[ "$NROOTS" == "1" ]] || abort "vhost has $NROOTS distinct root values; expected 1" LIVEROOT
[[ ! -e "$NEW_REL_DIR" ]] || abort "new root $NEW_REL_DIR already exists; refusing to reuse/overwrite (set NEW_REL_DIR to a new name)" NEWROOT_EXISTS
grep -qF "$NEW_REL_DIR" "$VHOST_CONF" && abort "vhost already references the new root" NEWROOT_EXISTS

# Confirm new overlay paths are not already on live (refuse unexpected overwrite of unknowns)
IFS=',' read -r -a NEW_ARR <<< "$EXPECT_NEW"
for rel in "${NEW_ARR[@]}"; do
  [[ -n "$rel" ]] || continue
  [[ ! -e "$CURRENT_ROOT/$rel" ]] || abort "live already has $rel; refusing to overwrite a path expected to be new" DRIFT
done

# Canaries must exist on live (skip quietly only if the path was never deployed)
CANARIES_PRESENT=()
for p in "${CANARY_PATHS[@]}"; do
  if [[ -f "$CURRENT_ROOT/$p" ]]; then
    CANARIES_PRESENT+=("$p")
  else
    echo "WARN: canary $p not present on live; skipping" | tee -a "$LOG"
  fi
done
[[ ${#CANARIES_PRESENT[@]} -ge 1 ]] || abort "no canary files found on live root" DRIFT

mkdir -p "$BACKUP_BASE" && chmod 700 "$BACKUP_BASE"
echo "PRE_OK OLD_ROOT=$CURRENT_ROOT BACKUP_BASE=$BACKUP_BASE" | tee -a "$LOG"

# ---- download overlay ----
mkdir -p "$CACHE_DIR" || abort "cannot create cache dir" DOWNLOAD
fetch_file() {
  local rel="$1" exp="$2" dest="$3" part="$3.part" host url round
  if [[ -f "$dest" && "$(sha "$dest")" == "$exp" ]]; then echo "CACHED $rel" | tee -a "$LOG"; return 0; fi
  for round in 1 2 3 4 5 6; do
    for host in "${MIRROR_ARR[@]}"; do
      url="$(url_for "$host" "$rel")"; rm -f "$part"
      if curl --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 180 -fsSL "$url" -o "$part"; then
        if [[ "$(sha "$part")" == "$exp" ]]; then mv -f "$part" "$dest"; echo "GOT $rel mirror=$host" | tee -a "$LOG"; return 0; fi
        echo "WARN: sha256 mismatch from $host for $rel (round $round) got=$(sha "$part")" | tee -a "$LOG"
      else echo "WARN: curl failed $host for $rel (round $round)" | tee -a "$LOG"; fi
      rm -f "$part"
    done
    sleep 8
  done
  return 1
}

fetch_file "$OVL/$TAR_NAME" "$TAR_SHA" "$CACHE_DIR/$TAR_NAME" || abort "download failed: $OVL/$TAR_NAME" DOWNLOAD

MAN_DEST="$CACHE_DIR/$MAN_NAME"
got_man=0
if [[ -f "$MAN_DEST" ]] && grep -qE '^[0-9a-f]{64}  ' "$MAN_DEST"; then got_man=1; echo "CACHED $MAN_NAME" | tee -a "$LOG"; fi
if [[ "$got_man" != "1" ]]; then
  for round in 1 2 3 4 5 6; do
    for host in "${MIRROR_ARR[@]}"; do
      url="$(url_for "$host" "$OVL/$MAN_NAME")"
      if curl --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 60 -fsSL "$url" -o "$MAN_DEST.part"; then
        if grep -qE '^[0-9a-f]{64}  ' "$MAN_DEST.part"; then mv -f "$MAN_DEST.part" "$MAN_DEST"; got_man=1; echo "GOT $MAN_NAME mirror=$host" | tee -a "$LOG"; break 2; fi
      fi
      rm -f "$MAN_DEST.part"
    done
    sleep 5
  done
fi
[[ "$got_man" == "1" && -f "$MAN_DEST" ]] || abort "download failed: $OVL/$MAN_NAME" DOWNLOAD
NFILES=$(grep -cE '^[0-9a-f]{64}  ' "$MAN_DEST" || true)
[[ "$NFILES" -eq 124 ]] || abort "manifest has $NFILES files, expected 124" DOWNLOAD
echo "DOWNLOAD_OK tar=$TAR_SHA nfiles=$NFILES" | tee -a "$LOG"

# ---- stage new root ----
cp -a "$CURRENT_ROOT" "$NEW_REL_DIR" || abort "copy web root failed" COPY
if [[ -e "$NEW_REL_DIR/rollback.sh" ]]; then
  P=$(park "$NEW_REL_DIR/rollback.sh" "rollback.sh.inherited_from_$(basename "$CURRENT_ROOT").disabled") && chmod 600 "$P" && echo "INHERITED_ROLLBACK_PARKED $P" | tee -a "$LOG"
fi

EXTRACT="$TMPD/ovl"
mkdir -p "$EXTRACT"
tar -xzf "$CACHE_DIR/$TAR_NAME" -C "$EXTRACT" || abort "tar extract failed" STAGE
while read -r exp rel; do
  [[ -n "$rel" ]] || continue
  [[ -f "$EXTRACT/$rel" ]] || abort "overlay missing $rel" STAGE
  [[ "$(sha "$EXTRACT/$rel")" == "$exp" ]] || abort "overlay sha mismatch $rel" STAGE
done < <(awk '{print $1, $2}' "$MAN_DEST")
echo "OVERLAY_SHA_OK n=$NFILES" | tee -a "$LOG"

while read -r exp rel; do
  [[ -n "$rel" ]] || continue
  T="$NEW_REL_DIR/$rel"
  mkdir -p "$(dirname "$T")"
  if [[ -e "$CURRENT_ROOT/$rel" ]]; then
    ref="$CURRENT_ROOT/$rel"
  else
    ref="$CURRENT_ROOT/index.html"
  fi
  cp "$EXTRACT/$rel" "$TMPD/f"
  chown --reference="$ref" "$TMPD/f" 2>/dev/null || true
  chmod --reference="$ref" "$TMPD/f" 2>/dev/null || chmod 644 "$TMPD/f"
  cat "$TMPD/f" > "$T" || abort "install $rel failed" INSTALL
  [[ "$(sha "$T")" == "$exp" ]] || abort "staged $rel sha mismatch" STAGE
done < <(awk '{print $1, $2}' "$MAN_DEST")

python3 - "$CURRENT_ROOT" "$NEW_REL_DIR" "$EXPECT_NEW" <<'STAGE_DIFF_PY' || abort "new root differs from live root beyond the overlay" STAGE_DIFF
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
for rel in sorted(exp-(new_set-old_set)):
    unexpected.append('absent '+rel)
for rel in sorted(old_set-new_set):
    if rel == 'rollback.sh': continue
    unexpected.append('missing '+rel)
if unexpected:
    sys.stderr.write('UNEXPECTED:\n'+'\n'.join(unexpected[:40])+'\n')
    sys.exit(1)
sys.exit(0)
STAGE_DIFF_PY

# Content checks on staged homepage / key pages
I="$NEW_REL_DIR/index.html"
for pat in \
  'w-20261130-93b207d3' \
  'china-inlicensing-2026' \
  'deal_china_inlicensing_20261130_v1.webp' \
  'deal_zhongmou_zm02_20261130_v1.webp' \
  'deal_nmpa_class1_20261130_v1.webp' \
  '反向'; do
  grep -qF "$pat" "$I" || abort "staged homepage missing: $pat" STAGE
done
# Deal slugs live in feed JSON and sitemap — not all are literal strings in index.html.
for src in content/latest.json content/weekly_deals.js sitemap.xml; do
  F="$NEW_REL_DIR/$src"
  for pat in 'zhongmou-zm02-license' 'nmpa-class1-20261126' 'china-inlicensing-2026'; do
    grep -qF "$pat" "$F" || abort "staged $src missing: $pat" STAGE
  done
done
grep -qE 'deal_74_2026112' "$I" || abort "staged homepage dropped deal_74 cover mapping" STAGE
grep -qE 'preview-ribbon|此页为未上线预览|勿合并' "$I" && abort "preview text in staged homepage" STAGE
grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && abort "staged homepage still references Google Fonts" STAGE

P6="$NEW_REL_DIR/pages/newco-part6.html"
[[ -f "$P6" ]] || abort "staged newco-part6.html missing" STAGE
grep -qF '首付水平主要取决于开发阶段与买方类型' "$P6" || abort "part6 missing official title" STAGE
grep -qE '75' "$P6" || abort "part6 missing Phase III median 75" STAGE
grep -qF 'InLight 编辑部' "$P6" || abort "part6 missing InLight 编辑部 byline" STAGE

NR="$NEW_REL_DIR/pages/newco-report.html"
grep -qF '第6期' "$NR" || abort "directory missing 第6期" STAGE
grep -qF '2026-11-30' "$NR" || abort "directory missing Part 6 date 2026-11-30" STAGE
grep -qF 'newco-part6.html' "$NR" || abort "directory missing newco-part6.html link" STAGE

CAST="$NEW_REL_DIR/pages/article/w-20261130-93b207d3.html"
grep -qF 'InLight 编辑部' "$CAST" || abort "CAST page missing InLight 编辑部 byline" STAGE
BD="$NEW_REL_DIR/pages/article/china-inlicensing-2026.html"
grep -qE '不到 10 亿美元|不到10亿美元' "$BD" || abort "Reverse BD page missing locked <US\$1B wording" STAGE
grep -qE '超过 20 亿美元|超过20亿美元' "$BD" || abort "Reverse BD page missing locked >US\$2B wording" STAGE

for p in "${CANARIES_PRESENT[@]}"; do
  [[ "$(sha "$NEW_REL_DIR/$p")" == "$(sha "$CURRENT_ROOT/$p")" ]] || abort "$p changed in staged root" STAGE
done
echo "STAGE_OK" | tee -a "$LOG"

BACKUP_CONF="${VHOST_CONF}.bak.weekly_v1.$TS"
[[ -e "$BACKUP_CONF" ]] && { BACKUP_CONF=""; abort "vhost backup name exists" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_CONF" || { BACKUP_CONF=""; abort "vhost backup failed" BACKUP; }
cp -a "$VHOST_CONF" "$BACKUP_BASE/inlightbio.cn.conf.bak.weekly_v1.$TS" || abort "second vhost backup failed" BACKUP
cat > "$NEW_REL_DIR/rollback.sh" <<RB
#!/usr/bin/env bash
# Roll back 2026-11-30 weekly_v1 deploy: web root -> $CURRENT_ROOT. Deletes nothing.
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
cp -a "$NEW_REL_DIR/rollback.sh" "$BACKUP_BASE/rollback_weekly_v1.sh"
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
verify_path() {
  local dest="$1" exp="$2" path="$1" ok=0 C
  [[ "$dest" == "index.html" ]] && path=""
  for i in 1 2 3 4 5; do
    C=$(curl -s --retry 3 --retry-delay 2 "${curl_resolve[@]}" -o "$VT" -w '%{http_code}' "$SITE_ORIGIN/$path" || true)
    [[ "$C" == "200" && "$(sha "$VT")" == "$exp" ]] && { ok=1; break; }
    sleep 2
  done
  [[ "$ok" == "1" ]] || fail_restored "live /$path HTTP ${C:-000} sha $(sha "$VT") is not the new file" VERIFY_FILE
}

while read -r exp rel; do
  case "$rel" in
    index.html|pages/article/w-20261130-93b207d3.html|pages/article/china-inlicensing-2026.html|pages/article/zhongmou-zm02-license.html|pages/article/nmpa-class1-20261126.html|pages/newco-part6.html|pages/newco-report.html|img/pal/deals/v12/deal_china_inlicensing_20261130_v1.webp|content/weekly/2026-11-30/images/w-20261130-93b207d3_card_20261130_v1.webp|img/newco-report/p6/01_stage_median_cn_v1.png|sitemap.xml)
      verify_path "$rel" "$exp"
      ;;
  esac
done < <(awk '{print $1, $2}' "$MAN_DEST")
echo "VERIFY_FILES_OK" | tee -a "$LOG"

grep -qE 'fonts\.googleapis\.com|fonts\.gstatic\.com' "$I" && fail_restored "homepage references Google Fonts" VERIFY_NO_GOOGLE_FONTS
C=$(curl -s --retry 3 "${curl_resolve[@]}" -o "$TMPD/live_index.html" -w '%{http_code}' "$SITE_ORIGIN/" || true)
[[ "$C" == "200" ]] || fail_restored "live homepage HTTP $C" VERIFY_FILE
grep -qF 'w-20261130-93b207d3' "$TMPD/live_index.html" || fail_restored "live homepage missing CAST slug" VERIFY_CONTENT
grep -qF 'china-inlicensing-2026' "$TMPD/live_index.html" || fail_restored "live homepage missing Reverse BD slug" VERIFY_CONTENT
grep -qF 'deal_zhongmou_zm02_20261130_v1.webp' "$TMPD/live_index.html" || fail_restored "live homepage missing Zhongmou cover" VERIFY_CONTENT
# Part 6 is on the NewCo directory / dedicated page, not the homepage card.
C=$(curl -s --retry 3 "${curl_resolve[@]}" -o "$TMPD/live_p6.html" -w '%{http_code}' "$SITE_ORIGIN/pages/newco-part6.html" || true)
[[ "$C" == "200" ]] || fail_restored "live part6 HTTP $C" VERIFY_CONTENT
grep -qF '首付水平主要取决于开发阶段与买方类型' "$TMPD/live_p6.html" || fail_restored "live part6 missing official title" VERIFY_CONTENT

for p in "${CANARIES_PRESENT[@]}"; do
  C=$(curl -s --retry 3 -o "$TMPD/c" -w '%{http_code}' "${curl_resolve[@]}" "$SITE_ORIGIN/$p" || true)
  [[ "$C" == "200" && "$(sha "$TMPD/c")" == "$(sha "$CURRENT_ROOT/$p")" ]] || fail_restored "$p HTTP $C or sha changed" VERIFY_CANARY
done
echo "VERIFY_CANARIES_OK" | tee -a "$LOG"
summary "DEPLOY_OK" | tee -a "$LOG"
echo "ROLLBACK: bash $NEW_REL_DIR/rollback.sh"
exit 0
