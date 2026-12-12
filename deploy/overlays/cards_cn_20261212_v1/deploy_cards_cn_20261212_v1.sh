#!/bin/bash
# InLightBio CN in-place update 2026-12-12: replacement card covers for DFNB9, 4X3, NLRP3 and SABCS
# (watercolor science cards, blue-system deal covers), mech figures moved into the deal/conf article bodies,
# and the internal [待确认] markers removed from the 4 pages.
# Source: therasik-inlight main 81dedf6 (PR #178). Tarball passed the card gate (tools/inlight_card_gate.py, GATE RESULT: PASS 4/4).
# Overlays the tarball onto the live web root. Deletes nothing.
# Downloads ONLY via jsDelivr (pinned commit, gcore first; never raw.githubusercontent), checks sha256,
# backs up every overwritten file, writes rollback.sh, extracts, verifies byte-for-byte, curls live URLs, prints DEPLOY_OK.
# Usage (Aliyun SWAS Cloud Assistant, as root): bash deploy_cards_cn_20261212_v1.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
PIN="${PIN:-fa26bea7721a4f6aec432580183ea64330951e6d}"
RELPATH="deploy/overlays/cards_cn_20261212_v1"
MIRRORS="${MIRRORS:-gcore.jsdelivr.net cdn.jsdelivr.net fastly.jsdelivr.net}"
TAR="overlay_cards_cn_20261212_v1.tar.gz"
TAR_SHA="6910ca5e943ffb1b7ed11f6e4ba04e86d11ca36cf750b99d16b647ae61ee9613"
BK="${BKBASE:-/root/inlight_backups_cards_20261212_cn_v1}/$(date +%Y%m%d_%H%M%S)"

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
         pages/article/w-20261216-6b1f2a90.html content/weekly_deals.js sitemap.xml index.html; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$SITE/$p?nc=$RANDOM$$" || true)
  echo "LIVE $code $p"; [[ "$code" == "200" ]] || allok=0
done

curl -s --max-time 20 "$SITE/pages/article/w-20261216-6b1f2a90.html?nc=$RANDOM" -o "$BK/live_pe.html" || true
if grep -qF "6b1f2a90_fig_zh_v2_web.webp" "$BK/live_pe.html"; then
  echo "LIVE_PE_V2_OK"
else
  echo "LIVE_PE_V2_MISSING"; allok=0
fi

curl -s --max-time 20 "$SITE/?nc=$RANDOM" -o "$BK/live_home.html" || true
lead=$(python3 - "$BK/live_home.html" <<'PY'
import json, sys
s = open(sys.argv[1], encoding="utf-8").read()
i = s.find("const CAT=")
if i < 0:
    print("NO_CAT"); raise SystemExit
d, _ = json.JSONDecoder().raw_decode(s[i + 10:])
print(d[0]["id"] if d else "EMPTY")
PY
)
echo "LIVE_HOME_LEAD $lead"
if [[ "$lead" == "w-20261216-6b1f2a90" ]]; then
  echo "LIVE_HOME_LEAD_PE_OK"
else
  echo "LIVE_HOME_LEAD_NOT_PE"; allok=0
fi
if grep -qF 'href="pages/article/w-20261216-6b1f2a90.html"' "$BK/live_home.html"; then
  echo "LIVE_HOME_FEATURE_PE_OK"
else
  echo "LIVE_HOME_FEATURE_PE_MISSING"; allok=0
fi

python3 - "$BK/live_home.html" <<'PY' > "$BK/lead_sums.txt"
import json, sys
s = open(sys.argv[1], encoding='utf-8').read()
i = s.find('const CAT=')
d, _ = json.JSONDecoder().raw_decode(s[i + 10:])
by = {a['id']: a for a in d}
for aid in ('w-20261207-9611b4342a', 'w-20261207-535259bddb'):
    a = by.get(aid) or {}
    val = (a.get('sum') or a.get('quick_look') or '').strip()
    print(aid + '\t' + val.replace(chr(10), ' '))
PY
while IFS=$'\t' read -r aid val; do
  echo "LIVE_SUM $aid ${val:0:24}"
  if [[ -z "$val" || "$val" == "导语：" || "$val" == "导语:" || "$val" == "导语" ]]; then
    echo "LIVE_SUM_BARE_LABEL $aid"; allok=0
  else
    echo "LIVE_SUM_OK $aid"
  fi
done < "$BK/lead_sums.txt"

for aid in w-20261207-9611b4342a w-20261207-535259bddb; do
  curl -s --max-time 20 "$SITE/pages/article/$aid.html?nc=$RANDOM" -o "$BK/live_$aid.html" || true
  if grep -qF "<p><b>导语：</b></p>" "$BK/live_$aid.html" || grep -qE "^[[:space:]]*导语：[[:space:]]*$" "$BK/live_$aid.html"; then
    echo "LIVE_DAOYU_LABEL_PRESENT $aid"; allok=0
  else
    echo "LIVE_DAOYU_LABEL_ABSENT $aid"
  fi
done

# sitemap keeps the standalone deal/conf/newco pages and the 3 weekly science pages
curl -s --max-time 20 "$SITE/sitemap.xml?nc=$RANDOM" -o "$BK/live_sitemap.xml" || true
for s in ulefnersen-fusion-als ribo-sobi-sirna-option china-inlicensing-2026 zhongmou-zm02-license nmpa-class1-20261126 newco-part6 \
         deal-nlrp3-bms-kiniksa conf-sabcs-sactmt-tnbc w-20261207-9611b4342a w-20261207-535259bddb w-20261216-6b1f2a90; do
  if grep -qF "$s" "$BK/live_sitemap.xml"; then echo "LIVE_SITEMAP_OK $s"; else echo "LIVE_SITEMAP_MISSING $s"; allok=0; fi
done

# new cover filenames are referenced by the homepage (science card_img in CAT, deal covers in DEAL_ART_V7)
for c in w-20261207-9611b4342a_card_v2_web.webp w-20261207-535259bddb_card_v2_web.webp \
         deal_nlrp3_bms_kiniksa_20261215_v1_web.webp conf_sabcs_sactmt_20261215_v1_web.webp; do
  if grep -qF "$c" "$BK/live_home.html"; then echo "LIVE_HOME_COVER_REF_OK $c"; else echo "LIVE_HOME_COVER_REF_MISSING $c"; allok=0; fi
done
for c in deal_nlrp3_mech_20261215_v1_web.webp conf_sabcs_sactmt_mech_20261215_v1_web.webp w-20261207-9611b4342a_card_v1.webp w-20261207-535259bddb_card_v1_web.webp; do
  if grep -qF "$c" "$BK/live_home.html"; then echo "LIVE_HOME_OLD_COVER_STILL_REFERENCED $c"; allok=0; fi
done

# new images return 200
for p in img/w-20261207-9611b4342a_card_v2_web.webp img/w-20261207-535259bddb_card_v2_web.webp \
         img/pal/deals/v12/deal_nlrp3_bms_kiniksa_20261215_v1_web.webp img/pal/deals/v12/deal_nlrp3_bms_kiniksa_20261215_v1.webp \
         img/pal/deals/v12/conf_sabcs_sactmt_20261215_v1_web.webp img/pal/deals/v12/conf_sabcs_sactmt_20261215_v1.webp; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$SITE/$p?nc=$RANDOM$$" || true)
  echo "LIVE_IMG $code $p"; [[ "$code" == "200" ]] || allok=0
done

# no internal [待确认] marker on the 4 pages
for pg in w-20261207-9611b4342a w-20261207-535259bddb deal-nlrp3-bms-kiniksa conf-sabcs-sactmt-tnbc; do
  curl -s --max-time 20 "$SITE/pages/article/$pg.html?nc=$RANDOM" -o "$BK/live_pg_$pg.html" || true
  if grep -qF "待确认" "$BK/live_pg_$pg.html"; then echo "LIVE_PLACEHOLDER_PRESENT $pg"; allok=0; else echo "LIVE_PLACEHOLDER_ABSENT $pg"; fi
done

if [[ $allok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (CDN cache lag possible; re-check in a minute) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
