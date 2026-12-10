#!/usr/bin/env bash
# InLightBio CN in-place update 2026-12-10 (Ribo-Sobi, ulefnersen, PE lipid)
# Overlays files from therasik-inlight 8626b0d (PR #169) onto the live web root. Deletes nothing.
# Backs up every file it will overwrite; rollback.sh restores them and removes the newly added ones.
set -euo pipefail
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
TAR="${1:?usage: $0 overlay.tar.gz}"
BK="${BKBASE:-/root/inlight_backups_20261210_cn}/$(date +%Y%m%d_%H%M%S)"
[[ -d "$ROOT/pages/article" ]] || { echo "FAIL_ROOT_NOCHANGE $ROOT"; exit 1; }
mkdir -p "$BK"
tar -tzf "$TAR" | grep -v '/$' > "$BK/files.txt"
n=$(wc -l < "$BK/files.txt"); echo "OVERLAY_FILES n=$n"
: > "$BK/added.txt"
while IFS= read -r f; do
  case "$f" in /*|*..*) echo "FAIL_BAD_PATH $f"; exit 1;; esac
  if [[ -e "$ROOT/$f" ]]; then mkdir -p "$BK/old/$(dirname "$f")"; cp -p "$ROOT/$f" "$BK/old/$f"; else echo "$f" >> "$BK/added.txt"; fi
done < "$BK/files.txt"
echo "BACKUP_OK $BK (new files: $(wc -l < "$BK/added.txt"))"
cat > "$BK/rollback.sh" <<EOF
#!/usr/bin/env bash
set -e
if [ -d "$BK/old" ]; then cd "$BK/old"; find . -type f | while read -r f; do cp -p "\$f" "$ROOT/\$f"; done; fi
while IFS= read -r f; do [ -n "\$f" ] && rm -f "$ROOT/\$f"; done < "$BK/added.txt"
echo ROLLBACK_OK
EOF
chmod +x "$BK/rollback.sh"
tar -xzf "$TAR" -C "$ROOT" --no-same-owner
while IFS= read -r f; do chmod 644 "$ROOT/$f"; done < "$BK/files.txt"
tmp=$(mktemp -d); tar -xzf "$TAR" -C "$tmp"; bad=0
while IFS= read -r f; do cmp -s "$tmp/$f" "$ROOT/$f" || { echo "VERIFY_DIFF $f"; bad=1; }; done < "$BK/files.txt"; rm -rf "$tmp"
if [[ $bad -eq 0 ]]; then echo "VERIFY_FILES_OK"; else echo "FAIL_VERIFY run $BK/rollback.sh"; exit 1; fi
for p in pages/article/ribo-sobi-sirna-option.html pages/article/ulefnersen-fusion-als.html pages/article/w-20261216-6b1f2a90.html content/weekly_deals.js sitemap.xml; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "https://inlightbio.cn/$p?$RANDOM" || true); echo "LIVE $code $p"
done
echo "DEPLOY_OK ROOT=$ROOT ROLLBACK=$BK/rollback.sh"
