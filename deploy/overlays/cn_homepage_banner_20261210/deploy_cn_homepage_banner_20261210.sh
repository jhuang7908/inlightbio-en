#!/usr/bin/env bash
# InLightBio CN homepage hero band compression 2026-12-10 (desktop >=769px hero shorter)
# Source: therasik-inlight main 893f76b (PR #171). Overlays only index.html onto the live web root. Deletes nothing.
# Downloads the overlay tar from jsDelivr (pinned commit, mirror fallback), checks its sha256, backs up the current index.html, applies in place,
# verifies byte-for-byte, writes rollback.sh, then curls the live homepage.
# Usage (on the server, as root): bash deploy_cn_homepage_banner_20261210.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
# Aliyun CN server cannot reach raw.githubusercontent.com (SSL_ERROR_SYSCALL); fetch via jsDelivr mirrors pinned to commit 776a314b426c8bddcd5f0ad59b3a369e92c6980d.
PIN="${PIN:-776a314b426c8bddcd5f0ad59b3a369e92c6980d}"
RELPATH="deploy/overlays/cn_homepage_banner_20261210"
MIRRORS="${MIRRORS:-cdn.jsdelivr.net fastly.jsdelivr.net gcore.jsdelivr.net}"
TARNAME="overlay_cn_homepage_banner_20261210.tar.gz"
SHA="924443bcd5c9f627dfef7e4e659eb983753d2daca11dfb1e92af71b51ea73abb"
BK="${BKBASE:-/root/inlight_backups_20261210_cn_banner}/$(date +%Y%m%d_%H%M%S)"

[[ -f "$ROOT/index.html" && -d "$ROOT/pages/article" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
mkdir -p "$BK"
if [[ -n "${1:-}" ]]; then cp "$1" "$BK/$TARNAME"; got=local; else
  got=""
  for h in $MIRRORS; do
    rm -f "$BK/$TARNAME"
    if curl -fsSL --retry 2 --connect-timeout 15 --max-time 120 -o "$BK/$TARNAME" "https://$h/gh/jhuang7908/inlightbio-en@$PIN/$RELPATH/$TARNAME" && echo "$SHA  $BK/$TARNAME" | sha256sum -c - >/dev/null 2>&1; then got="$h"; break; fi
    echo "DOWNLOAD_FAIL_OR_SHA_MISMATCH via $h"
  done
  [[ -n "$got" ]] || { echo "FAIL_DOWNLOAD_NOCHANGE"; exit 1; }
fi
echo "TAR_SOURCE $got"
echo "$SHA  $BK/$TARNAME" | sha256sum -c - >/dev/null || { echo "FAIL_SHA256_NOCHANGE"; exit 1; }
echo "SHA256_OK $SHA"

mapfile -t LIST < <(tar -tzf "$BK/$TARNAME" | grep -v '/$')
[[ "${#LIST[@]}" -eq 1 && "${LIST[0]}" == "index.html" ]] || { echo "FAIL_UNEXPECTED_CONTENTS ${LIST[*]}"; exit 1; }

cp -p "$ROOT/index.html" "$BK/index.html.bak"
cat > "$BK/rollback.sh" <<EOF2
#!/usr/bin/env bash
set -e
cp -p "$BK/index.html.bak" "$ROOT/index.html"
echo ROLLBACK_OK
EOF2
chmod +x "$BK/rollback.sh"
echo "BACKUP_OK $BK/index.html.bak"

tar -xzf "$BK/$TARNAME" -C "$ROOT" --no-same-owner
chmod 644 "$ROOT/index.html"
tmp=$(mktemp -d); tar -xzf "$BK/$TARNAME" -C "$tmp"
if cmp -s "$tmp/index.html" "$ROOT/index.html"; then echo "VERIFY_FILES_OK"; else echo "FAIL_VERIFY run $BK/rollback.sh"; rm -rf "$tmp"; exit 1; fi
rm -rf "$tmp"

code=$(curl -s -o "$BK/live_index.html" -w '%{http_code}' --max-time 20 "https://inlightbio.cn/?nc=$RANDOM$$" || true)
echo "LIVE $code /"
ok=1
grep -qF '桌面（≥769px）hero 压矮' "$BK/live_index.html" && echo "LIVE_HERO_COMPRESS_CSS_OK" || { echo "LIVE_HERO_COMPRESS_CSS_MISSING"; ok=0; }
grep -qF '.hero-band{min-height:140px}' "$BK/live_index.html" && echo "LIVE_HERO_MINHEIGHT_OK" || { echo "LIVE_HERO_MINHEIGHT_MISSING"; ok=0; }
grep -qF 'T 细胞的“脂质武器”：CD8+ T 细胞分泌 PE 经内质网应激杀伤肿瘤' "$BK/live_index.html" && echo "LIVE_SCI_HERO_OK" || { echo "LIVE_SCI_HERO_MISSING"; ok=0; }
grep -qF 'href="pages/article/ribo-sobi-sirna-option.html"' "$BK/live_index.html" && echo "LIVE_DEAL_LINK_OK" || { echo "LIVE_DEAL_LINK_MISSING"; ok=0; }
if [[ "$code" == "200" && $ok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (cache?) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
