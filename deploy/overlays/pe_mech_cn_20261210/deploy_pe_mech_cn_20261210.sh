#!/usr/bin/env bash
# InLightBio CN PE-lipid science article: mechanism figure v2 (2026-12-10)
# Source: therasik-inlight main 67d2e4a (PR #172). Adds img/w-20261216-6b1f2a90_fig_zh_v2_web.webp and replaces
# pages/article/w-20261216-6b1f2a90.html (only change: figure src v1 -> v2). v1 image kept. Deletes nothing.
# Downloads both files from jsDelivr (pinned commit, gcore first), checks sha256, backs up every overwritten file,
# writes rollback.sh, then curls the live article and the new webp.
# Usage (on the server, as root): bash deploy_pe_mech_cn_20261210.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
# Aliyun CN server cannot reach raw.githubusercontent.com (SSL_ERROR_SYSCALL); fetch via jsDelivr pinned to commit 86284e2139cf425df861dacb568a54759b4872dd.
PIN="${PIN:-86284e2139cf425df861dacb568a54759b4872dd}"
RELPATH="deploy/overlays/pe_mech_cn_20261210"
MIRRORS="${MIRRORS:-gcore.jsdelivr.net cdn.jsdelivr.net fastly.jsdelivr.net}"
WEBP="w-20261216-6b1f2a90_fig_zh_v2_web.webp"
HTML="w-20261216-6b1f2a90.html"
WEBP_SHA="ebc0de657f436afe2d66af3c219a61a445b0fe7c167527cc99cff1607a18a43a"
HTML_SHA="2bc1e26aa7e8e2ce2be90d106591ca2ec663982481f13a591b6afac8860908a3"
# sha256 of the live article before this change (therasik-inlight 893f76b); refuse to overwrite anything else.
HTML_OLD_SHA="5e367138a228b8d9f7ebd68eca0db9db1526e22c06829d077999f8bec78f4b6b"
DST_WEBP="$ROOT/img/$WEBP"
DST_HTML="$ROOT/pages/article/$HTML"
BK="${BKBASE:-/root/inlight_backups_20261210_cn_pemech}/$(date +%Y%m%d_%H%M%S)"

[[ -f "$DST_HTML" && -d "$ROOT/img" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
cur=$(sha256sum "$DST_HTML" | cut -d' ' -f1)
if [[ "$cur" != "$HTML_OLD_SHA" && "$cur" != "$HTML_SHA" ]]; then echo "FAIL_LIVE_HTML_UNEXPECTED_NOCHANGE sha=$cur"; exit 1; fi
mkdir -p "$BK/dl"

fetch() { # $1 name, $2 sha
  local h
  for h in $MIRRORS; do
    rm -f "$BK/dl/$1"
    if curl -fsSL --retry 1 --connect-timeout 8 --max-time 25 -o "$BK/dl/$1" "https://$h/gh/jhuang7908/inlightbio-en@$PIN/$RELPATH/$1" && echo "$2  $BK/dl/$1" | sha256sum -c - >/dev/null 2>&1; then echo "SRC $1 $h"; return 0; fi
    echo "DOWNLOAD_FAIL_OR_SHA_MISMATCH $1 via $h"
  done
  return 1
}
fetch "$WEBP" "$WEBP_SHA" || { echo "FAIL_DOWNLOAD_NOCHANGE $WEBP"; exit 1; }
fetch "$HTML" "$HTML_SHA" || { echo "FAIL_DOWNLOAD_NOCHANGE $HTML"; exit 1; }
echo "SHA256_OK"

# backups (every file that already exists and gets overwritten)
printf '%s\n' '#!/usr/bin/env bash' 'set -e' > "$BK/rollback.sh"
cp -p "$DST_HTML" "$BK/$HTML.bak"
echo "cp -p '$BK/$HTML.bak' '$DST_HTML'" >> "$BK/rollback.sh"
if [[ -f "$DST_WEBP" ]]; then
  cp -p "$DST_WEBP" "$BK/$WEBP.bak"; echo "cp -p '$BK/$WEBP.bak' '$DST_WEBP'" >> "$BK/rollback.sh"
else
  echo "# $WEBP did not exist before; left in place (unreferenced after rollback). Nothing deleted." >> "$BK/rollback.sh"
fi
echo 'echo ROLLBACK_OK' >> "$BK/rollback.sh"; chmod +x "$BK/rollback.sh"
echo "BACKUP_OK $BK"

install -m 644 "$BK/dl/$WEBP" "$DST_WEBP"
install -m 644 "$BK/dl/$HTML" "$DST_HTML"
if cmp -s "$BK/dl/$WEBP" "$DST_WEBP" && cmp -s "$BK/dl/$HTML" "$DST_HTML"; then echo "VERIFY_FILES_OK"; else echo "FAIL_VERIFY run $BK/rollback.sh"; exit 1; fi

ok=1
code=$(curl -s -o "$BK/live_article.html" -w '%{http_code}' --max-time 15 "https://inlightbio.cn/pages/article/$HTML?nc=$RANDOM$$" || true)
echo "LIVE $code /pages/article/$HTML"
grep -qF "img/$WEBP" "$BK/live_article.html" && echo "LIVE_V2_REF_OK" || { echo "LIVE_V2_REF_MISSING"; ok=0; }
wcode=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "https://inlightbio.cn/img/$WEBP?nc=$RANDOM" || true)
echo "LIVE $wcode /img/$WEBP"
if [[ "$code" == "200" && "$wcode" == "200" && $ok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (cache?) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
