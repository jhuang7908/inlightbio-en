#!/bin/bash
# InLightBio CN weekly 2026-12-14: BAP1 Science feature + Innovent×Rani deal + LB2501 ASH brief.
# Source: therasik-inlight f4dc2d1cfcb198d633ae14bb7fb527d7eb3ef066. Card gate PASS 3/3.
# Overlays tarball onto live web root. Deletes nothing.
# Usage (Aliyun SWAS Cloud Assistant, as root): bash deploy_weekly_20261214_bap1.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
PIN="${PIN:?set PIN to the inlightbio-en commit SHA that contains this overlay}"
RELPATH="deploy/overlays/weekly_20261214_bap1"
MIRRORS="${MIRRORS:-gcore.jsdelivr.net cdn.jsdelivr.net fastly.jsdelivr.net}"
TAR="overlay_weekly_20261214_bap1.tar.gz"
TAR_SHA="97eeb2a2610916c3045307d8771dcc9aaaeb38ca8ed927a40f1fbd3d9f62961f"
BK="${BKBASE:-/root/inlight_backups_weekly_20261214_bap1}/$(date +%Y%m%d_%H%M%S)"

[[ ${#PIN} -eq 40 ]] || { echo "FAIL_PIN_NOCHANGE"; exit 1; }
[[ -d "$ROOT/pages/article" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
mkdir -p "$BK/dl"

fetch() {
  local h
  for h in $MIRRORS; do
    rm -f "$BK/dl/$TAR"
    if curl -fsSL --retry 1 --connect-timeout 8 --max-time 180 -o "$BK/dl/$TAR" "https://$h/gh/jhuang7908/inlightbio-en@$PIN/$RELPATH/$TAR" \
       && echo "$TAR_SHA  $BK/dl/$TAR" | sha256sum -c - >/dev/null 2>&1; then echo "SRC $h"; return 0; fi
    echo "DOWNLOAD_FAIL_OR_SHA_MISMATCH $h"
  done
  return 1
}
fetch || { echo "FAIL_DOWNLOAD_NOCHANGE $TAR"; exit 1; }
echo "SHA256_OK"
TARF="$BK/dl/$TAR"

tar -tzf "$TARF" | grep -v '/$' > "$BK/files.txt"
n=$(wc -l < "$BK/files.txt"); echo "OVERLAY_FILES n=$n"
: > "$BK/added.txt"
while IFS= read -r f; do
  case "$f" in /*|*..*) echo "FAIL_BAD_PATH $f"; exit 1;; esac
  if [[ -e "$ROOT/$f" ]]; then mkdir -p "$BK/old/$(dirname "$f")"; cp -p "$ROOT/$f" "$BK/old/$f"; else echo "$f" >> "$BK/added.txt"; fi
done < "$BK/files.txt"
echo "BACKUP_OK $BK (new files: $(wc -l < "$BK/added.txt"))"

cat > "$BK/rollback.sh" <<EOF
#!/bin/bash
set -e
if [ -d "$BK/old" ]; then cd "$BK/old"; find . -type f | while read -r f; do cp -p "$f" "$ROOT/$f"; done; fi
while IFS= read -r f; do [ -n "$f" ] && rm -f "$ROOT/$f"; done < "$BK/added.txt"
echo ROLLBACK_OK
EOF
chmod +x "$BK/rollback.sh"

tar -xzf "$TARF" -C "$ROOT" --no-same-owner
while IFS= read -r f; do chmod 644 "$ROOT/$f"; done < "$BK/files.txt"

tmp=$(mktemp -d); tar -xzf "$TARF" -C "$tmp"; bad=0
while IFS= read -r f; do cmp -s "$tmp/$f" "$ROOT/$f" || { echo "VERIFY_DIFF $f"; bad=1; }; done < "$BK/files.txt"; rm -rf "$tmp"
if [[ $bad -eq 0 ]]; then echo "VERIFY_FILES_OK"; else echo "FAIL_VERIFY run $BK/rollback.sh"; exit 1; fi

allok=1
for p in pages/article/w-20261214-e84058fe.html \\
         pages/article/deal-innovent-rani-picankibart.html \\
         pages/article/conf-legend-lb2501-ash.html \\
         content/weekly_deals.js sitemap.xml index.html \\
         img/w-20261214-e84058fe_card_v1.webp \\
         img/pal/deals/v12/deal_innovent_rani_20261214_v1_web.webp \\
         img/pal/deals/v12/conf_legend_lb2501_20261214_v1_web.webp; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$SITE/$p?nc=$RANDOM$$" || true)
  echo "LIVE $code $p"; [[ "$code" == "200" ]] || allok=0
done

curl -s --max-time 20 "$SITE/?nc=$RANDOM" -o "$BK/live_home.html" || true
lead=$(python3 - "$BK/live_home.html" <<'PY'
import json, sys
s = open(sys.argv[1], encoding='utf-8').read()
i = s.find('const CAT=')
if i < 0:
    print('NO_CAT'); raise SystemExit
d, _ = json.JSONDecoder().raw_decode(s[i + 10:])
print(d[0]['id'] if d else 'EMPTY')
PY
)
echo "LIVE_HOME_LEAD $lead"
if [[ "$lead" == "w-20261214-e84058fe" ]]; then echo "LIVE_HOME_LEAD_BAP1_OK"; else echo "LIVE_HOME_LEAD_NOT_BAP1"; allok=0; fi

for p in pages/article/w-20261214-e84058fe.html pages/article/deal-innovent-rani-picankibart.html pages/article/conf-legend-lb2501-ash.html; do
  curl -s --max-time 20 "$SITE/$p?nc=$RANDOM" -o "$BK/chk.html" || true
  if grep -qF '待确认' "$BK/chk.html"; then echo "LIVE_PLACEHOLDER $p"; allok=0; else echo "LIVE_CLEAN $p"; fi
done

if [[ $allok -eq 1 ]]; then echo "DEPLOY_OK ROOT=$ROOT BACKUP=$BK PIN=$PIN"; else echo "DEPLOY_PARTIAL_OR_FAIL ROOT=$ROOT BACKUP=$BK"; exit 1; fi
