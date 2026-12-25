#!/bin/bash
# InLightBio CN deploy, NewCo Part 9, prepared 2026-12-24. NOT RUN on any server.
# Pattern: newco_p08 aliyun deploy (sha locks, backup, auto-restore) plus the v9f_next safeguards:
# no set -e, every curl guarded, an EXIT trap that prints FAIL_EXIT if the script stops early,
# and a final line that is always DEPLOY_OK, DRY_RUN_OK, ALREADY_DEPLOYED_NOCHANGE or FAIL...
#
# Installs NEW pages/newco-part9.html and NEW img/newco-report/p9/*.png, and replaces
# pages/newco-report.html, pages/newco-part6.html, pages/newco-part7.html, pages/newco-part8.html
# (series list only). Touches only these 8 paths.
#
# Usage:
#   bash deploy_cn_20261224_newco_p9.sh            # deploy from the tar next to this script
#   DRY_RUN=1 bash deploy_cn_20261224_newco_p9.sh  # checks only, writes nothing under ROOT
# Optional: ROOT=/path SITE=https://inlightbio.cn OVERLAY_TAR=/path/to/tar BKBASE=/path
# If OVERLAY_TAR is unset and the tar is not next to this script, the tar is downloaded
# from the pinned commit on gcore.jsdelivr.net and checked against TAR_SHA.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
TAR_NAME="overlay_newco_p9_20261224_cn_v6.tar.gz"
# Pinned commit that holds the v6 tarball (deploy/overlays/newco_p9_20261224_cn_v6/).
TAR_PIN="bd02bc7335e8d487357454a50ca8f6b21b5aae95"
TAR_URL="https://gcore.jsdelivr.net/gh/jhuang7908/inlightbio-en@${TAR_PIN}/deploy/overlays/newco_p9_20261224_cn_v6/${TAR_NAME}"
DLDIR=""
cleanup_dl(){ [[ -n "$DLDIR" ]] && rm -rf "$DLDIR"; return 0; }
if [[ -n "${OVERLAY_TAR:-}" ]]; then
  TAR="$OVERLAY_TAR"
elif [[ -f "$HERE/$TAR_NAME" ]]; then
  TAR="$HERE/$TAR_NAME"
else
  DLDIR=$(mktemp -d) || { echo "FAIL TAR_DOWNLOAD_NOCHANGE mktemp"; FINISHED=1; exit 1; }
  TAR="$DLDIR/$TAR_NAME"
  dlrc=0
  curl -fsSL --retry 2 --connect-timeout 10 --max-time 180 -o "$TAR" "$TAR_URL" || dlrc=$?
  if [[ "$dlrc" -ne 0 ]]; then rm -rf "$DLDIR"; echo "FAIL TAR_DOWNLOAD_NOCHANGE rc=$dlrc $TAR_URL"; FINISHED=1; exit 1; fi
  echo "TAR_DOWNLOADED $TAR_URL"
fi
TAR_SHA="fd1d43ad70dc412f5e3211af4d75c5b4f17eaf93d36b0f15c49510d370fa0370"
DRY_RUN="${DRY_RUN:-0}"
BKBASE="${BKBASE:-/root/inlight_backups_20261224_newco_p9}"

# Current live files, checked 2026-12-24.
OLD_RPT=275c796d0322836819cff34ed1ccbf54d9d4925e0bcf3804a4b572ffd494fce2
OLD_P6=fed3a6eef1108277b20fc985bb6f77d1eead0ffc58137b1b1ffc824a4654cf38
OLD_P7=23a07190ce438614c4be6077ef49458310a8a81cbdd5d0926f394da78e7aa4bb
OLD_P8=e0d7bdc18ccd356bafc610d80324c1540fa5ef370d68b66e5003565235d01343
# Files in the overlay.
NEW_RPT=dfffa1885726f1714ab3e6eee9c83bb453c8be3a6ee3ac96e69af13befc5a9f0
NEW_P6=189ca84ab1a11b4656bf9671e879e1946786e8c3dc34899852bd04d3604b170d
NEW_P7=a044ffe9ef5685042a754e8ed4721e9bbd6eb7efa00ee0fd17e5921796ab2c88
NEW_P8=a2185683dfc4a35f567a92850c6846233eb33822eb3f4c19ecf8b5c2fe4f0fc1
NEW_P9=ae29b555a50c0e3868384949941318b60810456e430338dd79376990ed84c31e
NEW_IMG1=30e5a007ad8e7a6b2ceaa67a6925f6c81342aa34d35ff6e6f35d91b99306aa02
NEW_IMG2=e2abc256598bba379b1c036794529f5073df22d58e6d119ff2a3c15e96546ff6
NEW_IMG3=8588c5717f8fcb884a9ba68febb9775ac40519bcee30cbc2e13611f086a1e050

FINISHED=0
CHANGED=0
BK=""
on_exit() {
  rc=$?
  cleanup_dl
  if [[ "${FINISHED}" -ne 1 ]]; then
    echo "FAIL_EXIT rc=$rc"
    if [[ "$CHANGED" -eq 1 && -n "$BK" && -f "$BK/rollback.sh" ]]; then
      echo "FAIL_EXIT_ROLLING_BACK"
      bash "$BK/rollback.sh" || echo "ROLLBACK_FAILED"
      echo "FAIL unexpected_exit ROLLBACK_CMD bash $BK/rollback.sh"
    fi
  fi
  return 0
}
trap on_exit EXIT

sha(){ sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
die(){ echo "FAIL $1"; FINISHED=1; exit 1; }

RPT="$ROOT/pages/newco-report.html"
P6="$ROOT/pages/newco-part6.html"
P7="$ROOT/pages/newco-part7.html"
P8="$ROOT/pages/newco-part8.html"
P9="$ROOT/pages/newco-part9.html"
IDIR="$ROOT/img/newco-report/p9"
IP8="$ROOT/img/newco-report/p8"

[[ -d "$ROOT/pages" && -f "$RPT" && -f "$P6" && -f "$P7" && -f "$P8" ]] || die "ROOT_NOCHANGE root=$ROOT"
echo "ROOT=$ROOT"

if [[ "$(sha "$RPT")" == "$NEW_RPT" && "$(sha "$P6")" == "$NEW_P6" && "$(sha "$P7")" == "$NEW_P7" && "$(sha "$P8")" == "$NEW_P8" && "$(sha "$P9")" == "$NEW_P9" && "$(sha "$IDIR/01_quickread_cn.png")" == "$NEW_IMG1" && "$(sha "$IDIR/02_data_precedents_cn.png")" == "$NEW_IMG2" && "$(sha "$IDIR/03_cmc_timeline_cn.png")" == "$NEW_IMG3" ]]; then
  echo "ALREADY_DEPLOYED_NOCHANGE ROOT=$ROOT"; FINISHED=1; exit 0
fi
[[ "$(sha "$RPT")" == "$OLD_RPT" ]] || die "LIVE_REPORT_DRIFT_NOCHANGE got=$(sha "$RPT")"
[[ "$(sha "$P6")" == "$OLD_P6" ]] || die "LIVE_PART6_DRIFT_NOCHANGE got=$(sha "$P6")"
[[ "$(sha "$P7")" == "$OLD_P7" ]] || die "LIVE_PART7_DRIFT_NOCHANGE got=$(sha "$P7")"
[[ "$(sha "$P8")" == "$OLD_P8" ]] || die "LIVE_PART8_DRIFT_NOCHANGE got=$(sha "$P8")"
[[ ! -e "$P9" && ! -e "$IDIR" ]] || die "TARGET_EXISTS_NOCHANGE newco-part9.html or img/newco-report/p9 already exists"
echo "LIVE_SHA_LOCK_OK"

[[ -f "$TAR" ]] || die "TAR_MISSING_NOCHANGE $TAR"
[[ "$(sha "$TAR")" == "$TAR_SHA" ]] || die "TAR_SHA_NOCHANGE got=$(sha "$TAR")"
echo "TAR_SHA_OK"

STAGE=$(mktemp -d) || die "STAGE_NOCHANGE"
tar -xzf "$TAR" -C "$STAGE" || { rm -rf "$STAGE"; die "EXTRACT_NOCHANGE"; }
chk(){ [[ "$(sha "$STAGE/$1")" == "$2" ]] || { rm -rf "$STAGE"; die "OVERLAY_FILE_SHA_NOCHANGE $1"; }; }
chk pages/newco-report.html "$NEW_RPT"
chk pages/newco-part6.html "$NEW_P6"
chk pages/newco-part7.html "$NEW_P7"
chk pages/newco-part8.html "$NEW_P8"
chk pages/newco-part9.html "$NEW_P9"
chk img/newco-report/p9/01_quickread_cn.png "$NEW_IMG1"
chk img/newco-report/p9/02_data_precedents_cn.png "$NEW_IMG2"
chk img/newco-report/p9/03_cmc_timeline_cn.png "$NEW_IMG3"
echo "OVERLAY_FILES_SHA_OK"

if [[ "$DRY_RUN" == "1" ]]; then
  rm -rf "$STAGE"
  echo "DRY_RUN_OK ROOT=$ROOT (no files changed)"
  FINISHED=1
  exit 0
fi

BK="$BKBASE/$(date +%Y%m%d_%H%M%S)"
[[ ! -e "$BK" ]] || { rm -rf "$STAGE"; die "BACKUP_EXISTS_NOCHANGE $BK"; }
mkdir -p "$BK/old/pages" || { rm -rf "$STAGE"; die "BACKUP_NOCHANGE"; }
chmod 700 "$BK" || true
cp -p "$RPT" "$BK/old/pages/newco-report.html" && cp -p "$P6" "$BK/old/pages/newco-part6.html" && cp -p "$P7" "$BK/old/pages/newco-part7.html" && cp -p "$P8" "$BK/old/pages/newco-part8.html" || { rm -rf "$STAGE"; die "BACKUP_COPY_NOCHANGE"; }
[[ "$(sha "$BK/old/pages/newco-report.html")" == "$OLD_RPT" && "$(sha "$BK/old/pages/newco-part6.html")" == "$OLD_P6" && "$(sha "$BK/old/pages/newco-part7.html")" == "$OLD_P7" && "$(sha "$BK/old/pages/newco-part8.html")" == "$OLD_P8" ]] || { rm -rf "$STAGE"; die "BACKUP_SHA_NOCHANGE"; }
cat > "$BK/rollback.sh" <<EOF
#!/bin/bash
# Restores the four replaced pages and removes only the files this deploy added.
cp -p "$BK/old/pages/newco-report.html" "$RPT"
cp -p "$BK/old/pages/newco-part6.html" "$P6"
cp -p "$BK/old/pages/newco-part7.html" "$P7"
cp -p "$BK/old/pages/newco-part8.html" "$P8"
rm -f "$P9" "$P9.new" "$RPT.new" "$P6.new" "$P7.new" "$P8.new"
rm -f "$IDIR/01_quickread_cn.png" "$IDIR/02_data_precedents_cn.png" "$IDIR/03_cmc_timeline_cn.png" "$IDIR"/*.new
rmdir "$IDIR" 2>/dev/null
echo ROLLBACK_OK
EOF
chmod +x "$BK/rollback.sh" || true
echo "BACKUP_OK $BK"
echo "ROLLBACK_CMD bash $BK/rollback.sh"

rollback_and_exit() {
  echo "FAIL_ROLLING_BACK $1"
  bash "$BK/rollback.sh" || echo "ROLLBACK_FAILED"
  rm -rf "$STAGE"
  echo "FAIL $1 RESTORED ROLLBACK_CMD bash $BK/rollback.sh"
  FINISHED=1
  exit 1
}

CHANGED=1
mkdir "$IDIR" || rollback_and_exit mkdir
if [[ -d "$IP8" ]]; then chmod --reference="$IP8" "$IDIR" || true; chown --reference="$IP8" "$IDIR" 2>/dev/null || true; fi
iref="$P8"
inst() {
  local src="$1" dst="$2"
  cp "$src" "$dst.new" || return 1
  chmod --reference="$iref" "$dst.new" || true
  chown --reference="$iref" "$dst.new" 2>/dev/null || true
  mv -f "$dst.new" "$dst" || return 1
}
inst "$STAGE/img/newco-report/p9/01_quickread_cn.png" "$IDIR/01_quickread_cn.png" \
 && inst "$STAGE/img/newco-report/p9/02_data_precedents_cn.png" "$IDIR/02_data_precedents_cn.png" \
 && inst "$STAGE/img/newco-report/p9/03_cmc_timeline_cn.png" "$IDIR/03_cmc_timeline_cn.png" \
 && inst "$STAGE/pages/newco-part9.html" "$P9" \
 && inst "$STAGE/pages/newco-part6.html" "$P6" \
 && inst "$STAGE/pages/newco-part7.html" "$P7" \
 && inst "$STAGE/pages/newco-part8.html" "$P8" \
 && inst "$STAGE/pages/newco-report.html" "$RPT" \
 || rollback_and_exit copy
rm -rf "$STAGE"

if [[ "$(sha "$RPT")" != "$NEW_RPT" || "$(sha "$P6")" != "$NEW_P6" || "$(sha "$P7")" != "$NEW_P7" || "$(sha "$P8")" != "$NEW_P8" || "$(sha "$P9")" != "$NEW_P9" || "$(sha "$IDIR/01_quickread_cn.png")" != "$NEW_IMG1" || "$(sha "$IDIR/02_data_precedents_cn.png")" != "$NEW_IMG2" || "$(sha "$IDIR/03_cmc_timeline_cn.png")" != "$NEW_IMG3" ]]; then
  rollback_and_exit postcopy_sha
fi
echo "POSTCOPY_SHA_OK"

lv() {
  local p="$1" out rc
  out=$(mktemp)
  curl -s --retry 2 --max-time 30 -o "$out" "$SITE/$p?nc=$RANDOM$$" || rc=$?
  rc=${rc:-0}
  if [[ "$rc" -ne 0 ]]; then echo "LIVE_CURL_RC $rc $p" >&2; fi
  sha256sum "$out" | awk '{print $1}'
  rm -f "$out"
}
allok=1
check_live() {
  local p="$1" want="$2" got
  echo "LIVE_CHECK_START $p"
  got=$(lv "$p")
  if [[ "$got" == "$want" ]]; then echo "LIVE_OK $p"; else echo "LIVE_DIFF $p got=$got want=$want"; allok=0; fi
}
check_live pages/newco-report.html "$NEW_RPT"
check_live pages/newco-part6.html "$NEW_P6"
check_live pages/newco-part7.html "$NEW_P7"
check_live pages/newco-part8.html "$NEW_P8"
check_live pages/newco-part9.html "$NEW_P9"
check_live img/newco-report/p9/01_quickread_cn.png "$NEW_IMG1"
check_live img/newco-report/p9/02_data_precedents_cn.png "$NEW_IMG2"
check_live img/newco-report/p9/03_cmc_timeline_cn.png "$NEW_IMG3"

if [[ "$allok" -eq 1 ]]; then
  echo "DEPLOY_OK ROOT=$ROOT BACKUP=$BK"
  echo "ROLLBACK_CMD bash $BK/rollback.sh"
  FINISHED=1
  exit 0
fi
rollback_and_exit live_verify
