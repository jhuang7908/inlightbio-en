#!/bin/bash
# InLightBio CN in-place update 2026-12-12: PE lipid brief (w-20261216-6b1f2a90) 生成日期 2026-12-16 (future, planned issue date)
# -> 2026-12-10 (the day it was actually published). Also JSON-LD datePublished/dateModified, index.html CAT gen_date,
# published.json, search_index.json and sitemap lastmod. Slug/URL unchanged. Other article pages only change the
# search_index cache-bust ?v=.
# Source: therasik-inlight main 69f5392 (PR #180). No covers changed; card gate on the 8 newest CN cards/covers: PASS 8/8 (gate/).
# Overlays the tarball onto the live web root. Deletes nothing.
# Downloads ONLY via jsDelivr (pinned commit, gcore first; never raw.githubusercontent), checks sha256,
# backs up every overwritten file, writes rollback.sh, extracts, verifies byte-for-byte, checks live URLs, prints DEPLOY_OK.
# Usage (Aliyun SWAS Cloud Assistant, as root): bash deploy_datefix_cn_20261212_v1.sh
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
PIN="${PIN:-949ffa5bdc89f54c85bcc2d4b8a2f253740e4513}"
RELPATH="deploy/overlays/datefix_cn_20261212_v1"
MIRRORS="${MIRRORS:-gcore.jsdelivr.net cdn.jsdelivr.net fastly.jsdelivr.net}"
TAR="overlay_datefix_cn_20261212_v1.tar.gz"
TAR_SHA="caafba9be06c4d28bfbb06e6b74ca3f5a4a1e4098cf43940ba629e43b8301931"
BK="${BKBASE:-/root/inlight_backups_datefix_20261212_cn_v1}/$(date +%Y%m%d_%H%M%S)"
PE="pages/article/w-20261216-6b1f2a90.html"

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

# snapshot of every article page currently on the server (to prove nothing else changed unexpectedly)
snap() { (cd "$ROOT" && find pages/article -maxdepth 1 -name '*.html' -type f | sort | xargs sha256sum); }
snap > "$BK/pages_before.sha256"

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

# on-disk: no other article page changed except the search_index cache-bust version
snap > "$BK/pages_after.sha256"
python3 - "$BK/pages_before.sha256" "$BK/pages_after.sha256" "$BK/old" "$ROOT" "$BK/files.txt" <<'PY' || allok=0
import sys, os, re
before = dict(reversed(l.split(None, 1)) for l in open(sys.argv[1]).read().splitlines())
after = dict(reversed(l.split(None, 1)) for l in open(sys.argv[2]).read().splitlines())
olddir, root = sys.argv[3], sys.argv[4]
shipped = set(open(sys.argv[5]).read().split())
changed = sorted(p for p in set(before) | set(after) if before.get(p) != after.get(p))
bad = []
for p in changed:
    if p not in shipped:
        bad.append((p, "changed but not in overlay")); continue
    if p == "pages/article/w-20261216-6b1f2a90.html":
        continue
    a = open(os.path.join(olddir, p), encoding="utf-8").read()
    b = open(os.path.join(root, p), encoding="utf-8").read()
    norm = lambda s: re.sub(r"search_index\.json\?v=[0-9a-f]+", "search_index.json?v=X", s)
    if norm(a) != norm(b):
        bad.append((p, "content changed beyond cache-bust"))
print("DISK_ARTICLE_PAGES_CHANGED", len(changed))
for p, why in bad:
    print("DISK_UNEXPECTED_CHANGE", p, why)
print("DISK_OTHER_PAGES_ONLY_CACHEBUST_OK" if not bad else "DISK_OTHER_PAGES_CHECK_FAILED")
sys.exit(1 if bad else 0)
PY

for p in "$PE" pages/article/w-20261207-9611b4342a.html pages/article/w-20261207-535259bddb.html \
         pages/article/deal-nlrp3-bms-kiniksa.html pages/article/conf-sabcs-sactmt-tnbc.html \
         pages/article/ribo-sobi-sirna-option.html pages/article/ulefnersen-fusion-als.html sitemap.xml index.html; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$SITE/$p?nc=$RANDOM$$" || true)
  echo "LIVE $code $p"; [[ "$code" == "200" ]] || allok=0
done

# PE page: new 生成日期, JSON-LD dates, no future 2026-12-16 date left except image paths / slug
curl -s --max-time 20 "$SITE/$PE?nc=$RANDOM" -o "$BK/live_pe.html" || true
if grep -qF '<time datetime="2026-12-10">2026 年 12 月 10 日</time>' "$BK/live_pe.html" \
   && grep -qF '"datePublished": "2026-12-10"' "$BK/live_pe.html" \
   && grep -qF '"dateModified": "2026-12-10"' "$BK/live_pe.html" \
   && ! grep -qF 'datetime="2026-12-16"' "$BK/live_pe.html" \
   && ! grep -qF '"datePublished": "2026-12-16"' "$BK/live_pe.html"; then
  echo "LIVE_PE_GENDATE_20261210_OK"
else
  echo "LIVE_PE_GENDATE_NOT_FIXED"; allok=0
fi
if grep -qF "6b1f2a90_fig_zh_v2_web.webp" "$BK/live_pe.html"; then echo "LIVE_PE_V2_OK"; else echo "LIVE_PE_V2_MISSING"; allok=0; fi

# other science pages keep their 生成日期
for aid in w-20261207-9611b4342a w-20261207-535259bddb; do
  curl -s --max-time 20 "$SITE/pages/article/$aid.html?nc=$RANDOM" -o "$BK/live_$aid.html" || true
  if grep -qF '<time datetime="2026-12-11">' "$BK/live_$aid.html"; then echo "LIVE_OTHER_GENDATE_UNCHANGED $aid"; else echo "LIVE_OTHER_GENDATE_CHANGED $aid"; allok=0; fi
done

# homepage: PE still lead + feature, CAT gen_date updated
curl -s --max-time 20 "$SITE/?nc=$RANDOM" -o "$BK/live_home.html" || true
python3 - "$BK/live_home.html" <<'PY' || allok=0
import json, sys
s = open(sys.argv[1], encoding="utf-8").read()
i = s.find("const CAT=")
if i < 0:
    print("LIVE_HOME_NO_CAT"); raise SystemExit(1)
d, _ = json.JSONDecoder().raw_decode(s[i + 10:])
lead = d[0]["id"] if d else "EMPTY"
pe = next((a for a in d if a.get("id") == "w-20261216-6b1f2a90"), {})
ok = True
print("LIVE_HOME_LEAD", lead)
if lead == "w-20261216-6b1f2a90": print("LIVE_HOME_LEAD_PE_OK")
else: print("LIVE_HOME_LEAD_NOT_PE"); ok = False
print("LIVE_HOME_CAT_PE_GEN_DATE", pe.get("gen_date"))
if pe.get("gen_date") == "2026-12-10": print("LIVE_HOME_CAT_PE_GEN_DATE_OK")
else: print("LIVE_HOME_CAT_PE_GEN_DATE_WRONG"); ok = False
raise SystemExit(0 if ok else 1)
PY
if grep -qF 'id="week-feature-science"' "$BK/live_home.html" && grep -qF 'href="pages/article/w-20261216-6b1f2a90.html"' "$BK/live_home.html"; then
  echo "LIVE_HOME_FEATURE_PE_OK"
else
  echo "LIVE_HOME_FEATURE_PE_MISSING"; allok=0
fi

# sitemap: PE lastmod fixed, all entries still present, none lost vs backup
curl -s --max-time 20 "$SITE/sitemap.xml?nc=$RANDOM" -o "$BK/live_sitemap.xml" || true
if grep -qF 'w-20261216-6b1f2a90.html</loc><lastmod>2026-12-10</lastmod>' "$BK/live_sitemap.xml"; then echo "LIVE_SITEMAP_PE_LASTMOD_OK"; else echo "LIVE_SITEMAP_PE_LASTMOD_WRONG"; allok=0; fi
for s in ulefnersen-fusion-als ribo-sobi-sirna-option china-inlicensing-2026 zhongmou-zm02-license nmpa-class1-20261126 newco-part6 \
         deal-nlrp3-bms-kiniksa conf-sabcs-sactmt-tnbc w-20261207-9611b4342a w-20261207-535259bddb w-20261216-6b1f2a90; do
  if grep -qF "$s" "$BK/live_sitemap.xml"; then echo "LIVE_SITEMAP_OK $s"; else echo "LIVE_SITEMAP_MISSING $s"; allok=0; fi
done
nb=$(grep -o '<loc>' "$BK/old/sitemap.xml" | wc -l); nl=$(grep -o '<loc>' "$BK/live_sitemap.xml" | wc -l)
echo "LIVE_SITEMAP_COUNT before=$nb live=$nl"
if [[ "$nb" == "$nl" ]]; then echo "LIVE_SITEMAP_COUNT_OK"; else echo "LIVE_SITEMAP_COUNT_CHANGED"; allok=0; fi
if grep -qE '<lastmod>2026-12-(1[3-9]|[23][0-9])</lastmod>' "$BK/live_sitemap.xml"; then echo "LIVE_SITEMAP_FUTURE_LASTMOD_PRESENT"; allok=0; else echo "LIVE_SITEMAP_NO_FUTURE_LASTMOD_OK"; fi

if [[ $allok -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
else
  echo "DEPLOY_CHECK_FAILED (CDN cache lag possible; re-check in a minute) ROOT=$ROOT ROLLBACK=$BK/rollback.sh"; exit 1
fi
