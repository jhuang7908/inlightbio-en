#!/usr/bin/env bash
# InLightBio CN homepage hero update 2026-12-10 (academic lead -> PE lipid; industry lead -> Ribo-Sobi)
# Source: therasik-inlight main fabc3c8 (PR #170). Overlays only index.html onto the live web root. Deletes nothing.
# Downloads the overlay tar, checks its sha256, backs up the current index.html, applies in place,
# verifies byte-for-byte, writes rollback.sh, then curls the live homepage.
# Usage (on the server, as root): bash deploy_cn_homepage_heroes_20261210.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
BASE="${BASE:-https://raw.githubusercontent.com/jhuang7908/inlightbio-en/main/deploy/overlays/cn_homepage_heroes_20261210}"
TARNAME="overlay_cn_homepage_heroes_20261210.tar.gz"
SHA="8139b8c7e2a525a94f2d201e5a7b98f718ff70fa203c4f4808d397c7bce62253"
BK="${BKBASE:-/root/inlight_backups_20261210_cn_heroes}/$(date +%Y%m%d_%H%M%S)"

[[ -f "$ROOT/index.html" && -d "$ROOT/pages/article" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
mkdir -p "$BK"
if [[ -n "${1:-}" ]]; then cp "$1" "$BK/$TARNAME"; else curl -fsSL --max-time 120 -o "$BK/$TARNAME" "$BASE/$TARNAME"; fi
echo "$SHA  $BK/$TARNAME" | sha256sum -c - >/dev/null || { echo "FAIL_SHA256_NOCHANGE"; exit 1; }
echo "SHA256_OK $SHA"

mapfile -t LIST < <(tar -tzf "$BK/$TARNAME" | grep -v '/$')
[[ "${#LIST[@]}" -eq 1 && "${LIST[0]}" == "index.html" ]] || { echo "FAIL_UNEXPECTED_CONTENTS ${LIST[*]}"; exit 1; }

cp -p "$ROOT/index.html" "$BK/index.html.bak"
cat > "$BK/rollback.sh" <<EOF
#!/usr/bin/env bash
set -e
cp -p "$BK/index.html.bak" "$ROOT/index.html"
echo ROLLBACK_OK
EOF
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
grep -qF 'T 细胞的“脂质武器”：CD8+ T 细胞分泌 PE 经内质网应激杀伤肿瘤' "$BK/live_index.html" && echo "LIVE_SCI_HERO_OK" || { echo "LIVE_SCI_HERO_MISSING"; ok=0; }
grep -qF '瑞博生物 siRNA 平台出海 Sobi：首付 1 亿美元，10 个项目最高 44 亿' "$BK/live_index.html" && echo "LIVE_DEAL_HERO_OK" || { echo "LIVE_DEAL_HERO_MISSING"; ok=0; }
grep -qF 'href="pages/article/w-20261216-6b1f2a90.html"' "$BK/live_index.html" && echo "LIVE_SCI_LINK_OK" || { echo "LIVE_SCI_LINK_MISSING"; ok=0; }
grep -qF 'href="pages/article/ribo-sobi-sirna-option.html"' "$BK/live_index.html" && echo "LIVE_DEAL_LINK_OK" || { echo "LIVE_DEAL_LINK_MISSING"; ok=0; }
if [[ "$code" == "200" && $ok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (cache?) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
