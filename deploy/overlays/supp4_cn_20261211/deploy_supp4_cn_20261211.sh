#!/bin/bash
# InLightBio CN in-place update 2026-12-11: 4 supplementary articles
#   DFNB9 AAV gene therapy, 4X3 CAR-T (science); NLRP3 deals, SABCS sac-TMT (deal/conf).
# Source: therasik-inlight main ef8ee1ff846531b22795aeac70fc80fd20c1c815 (PR #173 + PE-figure fix #174).
# Overlays 102 files onto the live web root. Deletes nothing. Also re-ships the approved PE v2 mechanism figure.
# Downloads the tarball ONLY via jsDelivr (pinned commit, gcore first; never raw.githubusercontent), checks sha256,
# backs up every overwritten file, writes rollback.sh, extracts, verifies byte-for-byte, curls live URLs, prints DEPLOY_OK.
# Usage (Aliyun SWAS Cloud Assistant, as root): bash deploy_supp4_cn_20261211.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
# Aliyun CN server cannot reach raw.githubusercontent.com; fetch via jsDelivr pinned to this overlay's files merge commit.
PIN="${PIN:-f2de63097dd1c3264c66a77d73d4f99fd21a61eb}"
RELPATH="deploy/overlays/supp4_cn_20261211"
MIRRORS="${MIRRORS:-gcore.jsdelivr.net cdn.jsdelivr.net fastly.jsdelivr.net}"
TAR="overlay_supp4_cn_20261211.tar.gz"
TAR_SHA="4081b5ff377be01f7fa6220f10d51264fda253b8cd5eea400fb0f32485690aab"
BK="${BKBASE:-/root/inlight_backups_supp4_20261211_cn}/$(date +%Y%m%d_%H%M%S)"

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
if [ -d "$BK/old" ]; then cd "$BK/old"; find . -type f | while read -r f; do cp -p "\$f" "$ROOT/\$f"; done; fi
while IFS= read -r f; do [ -n "\$f" ] && rm -f "$ROOT/\$f"; done < "$BK/added.txt"
echo ROLLBACK_OK
EOF
chmod +x "$BK/rollback.sh"

tar -xzf "$TARF" -C "$ROOT" --no-same-owner
while IFS= read -r f; do chmod 644 "$ROOT/$f"; done < "$BK/files.txt"

tmp=$(mktemp -d); tar -xzf "$TARF" -C "$tmp"; bad=0
while IFS= read -r f; do cmp -s "$tmp/$f" "$ROOT/$f" || { echo "VERIFY_DIFF $f"; bad=1; }; done < "$BK/files.txt"; rm -rf "$tmp"
if [[ $bad -eq 0 ]]; then echo "VERIFY_FILES_OK"; else echo "FAIL_VERIFY run $BK/rollback.sh"; exit 1; fi

allok=1
for p in pages/article/w-20261207-9611b4342a.html pages/article/w-20261207-535259bddb.html \
         pages/article/deal-nlrp3-bms-kiniksa.html pages/article/conf-sabcs-sactmt-tnbc.html \
         pages/article/w-20261216-6b1f2a90.html content/weekly_deals.js sitemap.xml; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "https://inlightbio.cn/$p?nc=$RANDOM$$" || true)
  echo "LIVE $code $p"; [[ "$code" == "200" ]] || allok=0
done
if curl -s --max-time 20 "https://inlightbio.cn/pages/article/w-20261216-6b1f2a90.html?nc=$RANDOM" | grep -qF "6b1f2a90_fig_zh_v2_web.webp"; then
  echo "LIVE_PE_V2_OK"
else
  echo "LIVE_PE_V2_MISSING"; allok=0
fi
if [[ $allok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (CDN cache lag possible; re-check in a minute) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
