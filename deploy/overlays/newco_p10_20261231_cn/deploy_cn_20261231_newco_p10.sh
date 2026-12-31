#!/bin/bash
# InLightBio CN deploy, NewCo Part 10, 2026-12-31.
# Hosted version following NewCo Part 9 (inlightbio-en PR #141).
# Installs 4 new files and updates series lists on 5 existing NewCo pages; touches only 9 paths.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT="${ROOT:-/www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1}"
SITE="${SITE:-https://inlightbio.cn}"
DRY_RUN="${DRY_RUN:-0}"
BKBASE="${BKBASE:-/root/inlight_backups_20261231_newco_p10}"
BK="$BKBASE/$(date +%Y%m%d_%H%M%S)"
TAR_NAME="overlay_newco_p10_20261231_cn.tar.gz"
TAR_URL="https://gcore.jsdelivr.net/gh/jhuang7908/inlightbio-en@1c984d5393c6e6f9e8d77f4d735201fb8eadd5c7/deploy/overlays/newco_p10_20261231_cn/$TAR_NAME"
TAR_SHA="e28b737adc94c5a659c920b729d01be06cfb18317ca42effe1424766fae20ed5"
OLD_RPT="dfffa1885726f1714ab3e6eee9c83bb453c8be3a6ee3ac96e69af13befc5a9f0"
OLD_P6="b0e2864e9dea49ef038638ee61247ded4299300b29c75db8dfc44091c5e29a55"
OLD_P7="a044ffe9ef5685042a754e8ed4721e9bbd6eb7efa00ee0fd17e5921796ab2c88"
OLD_P8="a2185683dfc4a35f567a92850c6846233eb33822eb3f4c19ecf8b5c2fe4f0fc1"
OLD_P9="ae29b555a50c0e3868384949941318b60810456e430338dd79376990ed84c31e"
NEW_RPT="0add591ca9bb30d90b19bf8090ef4a071a069a1c2da003a4a5b341a5f9e1d06d"
NEW_P6="c95757d87387641e8d5cb51ae541677aa05e6816ea61f821d6a9a7a6d970941f"
NEW_P7="ab7c5bdabb6faf5e94f00287ca8f17c0a2f2abc4613919c55d78cc9ceb9c8bf0"
NEW_P8="8a4ff72811e354467e825c86d7aaeca34137b37560ebd03b26876ed6ab8859d3"
NEW_P9="9e7ad0ade6772c313b2dc927d98555324a02710e04fcc8f9efab9daa20b50eba"
NEW_P10="d51cb990dc93892fec52369a165b1164436ee462ced19ff964fdb94ba0e22aff"
NEW_IMG1="a226686b7001a03ebf59f88d52dbf7700c939f66ca53b2e6cb0a58fb8d812a24"
NEW_IMG2="81136001e8c2547a723790225ce100fcd558137fca91e1a0d774d27a7bceffb5"
NEW_IMG3="d5f499b276e41746c023382ea6d4edf5e985e78d1a6f03b40413706c0fc0bf3c"
FINISHED=0; CHANGED=0; STAGE=""; DLDIR=""
sha(){ sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
on_exit(){
 rc=$?
 [[ -n "$STAGE" ]] && rm -rf "$STAGE"
 [[ -n "$DLDIR" ]] && rm -rf "$DLDIR"
 if [[ "$FINISHED" -ne 1 ]]; then
   echo "FAIL_EXIT rc=$rc"
   if [[ "$CHANGED" -eq 1 && -f "$BK/rollback.sh" ]]; then
     echo "FAIL_EXIT_ROLLING_BACK"
     bash "$BK/rollback.sh" || echo "ROLLBACK_FAILED"
   fi
 fi
 return 0
}
trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
die(){ echo "FAIL $1"; FINISHED=1; exit 1; }
rb(){
 echo "FAIL_ROLLING_BACK $1"
 if bash "$BK/rollback.sh"; then echo "FAIL $1 RESTORED ROLLBACK_CMD bash $BK/rollback.sh"
 else echo "FAIL $1 ROLLBACK_FAILED ROLLBACK_CMD bash $BK/rollback.sh"; fi
 FINISHED=1; exit 1
}
[[ "$DRY_RUN" == 0 || "$DRY_RUN" == 1 ]] || die "DRY_RUN_VALUE_NOCHANGE"
[[ -d "$ROOT/pages" && -d "$ROOT/img/newco-report" ]] || die "ROOT_NOCHANGE root=$ROOT"
echo "ROOT=$ROOT"

allnew=1
[[ "$(sha "$ROOT/pages/newco-report.html")" == "0add591ca9bb30d90b19bf8090ef4a071a069a1c2da003a4a5b341a5f9e1d06d" ]] || allnew=0
[[ "$(sha "$ROOT/pages/newco-part6.html")" == "c95757d87387641e8d5cb51ae541677aa05e6816ea61f821d6a9a7a6d970941f" ]] || allnew=0
[[ "$(sha "$ROOT/pages/newco-part7.html")" == "ab7c5bdabb6faf5e94f00287ca8f17c0a2f2abc4613919c55d78cc9ceb9c8bf0" ]] || allnew=0
[[ "$(sha "$ROOT/pages/newco-part8.html")" == "8a4ff72811e354467e825c86d7aaeca34137b37560ebd03b26876ed6ab8859d3" ]] || allnew=0
[[ "$(sha "$ROOT/pages/newco-part9.html")" == "9e7ad0ade6772c313b2dc927d98555324a02710e04fcc8f9efab9daa20b50eba" ]] || allnew=0
[[ "$(sha "$ROOT/img/newco-report/p10/01_quickread_cn.png")" == "a226686b7001a03ebf59f88d52dbf7700c939f66ca53b2e6cb0a58fb8d812a24" ]] || allnew=0
[[ "$(sha "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png")" == "81136001e8c2547a723790225ce100fcd558137fca91e1a0d774d27a7bceffb5" ]] || allnew=0
[[ "$(sha "$ROOT/img/newco-report/p10/03_deal_counts_cn.png")" == "d5f499b276e41746c023382ea6d4edf5e985e78d1a6f03b40413706c0fc0bf3c" ]] || allnew=0
[[ "$(sha "$ROOT/pages/newco-part10.html")" == "d51cb990dc93892fec52369a165b1164436ee462ced19ff964fdb94ba0e22aff" ]] || allnew=0
if [[ "$allnew" == 1 ]]; then echo "ALREADY_DEPLOYED_NOCHANGE ROOT=$ROOT"; FINISHED=1; exit 0; fi
[[ "$(sha "$ROOT/pages/newco-report.html")" == "dfffa1885726f1714ab3e6eee9c83bb453c8be3a6ee3ac96e69af13befc5a9f0" ]] || die "LIVE_REPORT_DRIFT_NOCHANGE got=$(sha "$ROOT/pages/newco-report.html")"
[[ "$(sha "$ROOT/pages/newco-part6.html")" == "b0e2864e9dea49ef038638ee61247ded4299300b29c75db8dfc44091c5e29a55" ]] || die "LIVE_PART6_DRIFT_NOCHANGE got=$(sha "$ROOT/pages/newco-part6.html")"
[[ "$(sha "$ROOT/pages/newco-part7.html")" == "a044ffe9ef5685042a754e8ed4721e9bbd6eb7efa00ee0fd17e5921796ab2c88" ]] || die "LIVE_PART7_DRIFT_NOCHANGE got=$(sha "$ROOT/pages/newco-part7.html")"
[[ "$(sha "$ROOT/pages/newco-part8.html")" == "a2185683dfc4a35f567a92850c6846233eb33822eb3f4c19ecf8b5c2fe4f0fc1" ]] || die "LIVE_PART8_DRIFT_NOCHANGE got=$(sha "$ROOT/pages/newco-part8.html")"
[[ "$(sha "$ROOT/pages/newco-part9.html")" == "ae29b555a50c0e3868384949941318b60810456e430338dd79376990ed84c31e" ]] || die "LIVE_PART9_DRIFT_NOCHANGE got=$(sha "$ROOT/pages/newco-part9.html")"
[[ ! -e "$ROOT/pages/newco-part10.html" && ! -L "$ROOT/pages/newco-part10.html" && ! -e "$ROOT/img/newco-report/p10" && ! -L "$ROOT/img/newco-report/p10" ]] || die "TARGET_EXISTS_NOCHANGE"
[[ ! -e "$ROOT/pages/newco-report.html.new" && ! -L "$ROOT/pages/newco-report.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-report.html.new"
[[ ! -e "$ROOT/pages/newco-part6.html.new" && ! -L "$ROOT/pages/newco-part6.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-part6.html.new"
[[ ! -e "$ROOT/pages/newco-part7.html.new" && ! -L "$ROOT/pages/newco-part7.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-part7.html.new"
[[ ! -e "$ROOT/pages/newco-part8.html.new" && ! -L "$ROOT/pages/newco-part8.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-part8.html.new"
[[ ! -e "$ROOT/pages/newco-part9.html.new" && ! -L "$ROOT/pages/newco-part9.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-part9.html.new"
[[ ! -e "$ROOT/img/newco-report/p10/01_quickread_cn.png.new" && ! -L "$ROOT/img/newco-report/p10/01_quickread_cn.png.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE img/newco-report/p10/01_quickread_cn.png.new"
[[ ! -e "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png.new" && ! -L "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE img/newco-report/p10/02_policy_matrix_cn.png.new"
[[ ! -e "$ROOT/img/newco-report/p10/03_deal_counts_cn.png.new" && ! -L "$ROOT/img/newco-report/p10/03_deal_counts_cn.png.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE img/newco-report/p10/03_deal_counts_cn.png.new"
[[ ! -e "$ROOT/pages/newco-part10.html.new" && ! -L "$ROOT/pages/newco-part10.html.new" ]] || die "TEMP_TARGET_EXISTS_NOCHANGE pages/newco-part10.html.new"
echo LIVE_SHA_LOCK_OK
if [[ -n "${OVERLAY_TAR:-}" ]]; then
 TAR="$OVERLAY_TAR"
elif [[ -n "${TAR:-}" ]]; then
 :
elif [[ -f "$HERE/$TAR_NAME" ]]; then
 TAR="$HERE/$TAR_NAME"
else
 DLDIR=$(mktemp -d) || die "TAR_DOWNLOAD_NOCHANGE"
 TAR="$DLDIR/$TAR_NAME"
 curl -fsSL --retry 2 --connect-timeout 10 --max-time 180 -o "$TAR" "$TAR_URL" || die "TAR_DOWNLOAD_NOCHANGE"
 echo "TAR_DOWNLOADED $TAR_URL"
fi
[[ -f "$TAR" ]] || die "TAR_MISSING_NOCHANGE $TAR"
[[ "$(sha "$TAR")" == "$TAR_SHA" ]] || die "TAR_SHA_NOCHANGE"
echo TAR_SHA_OK
STAGE=$(mktemp -d) || die "STAGE_NOCHANGE"
tar -xzf "$TAR" -C "$STAGE" || die "EXTRACT_NOCHANGE"
[[ "$(sha "$STAGE/pages/newco-report.html")" == "0add591ca9bb30d90b19bf8090ef4a071a069a1c2da003a4a5b341a5f9e1d06d" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-report.html"
[[ "$(sha "$STAGE/pages/newco-part6.html")" == "c95757d87387641e8d5cb51ae541677aa05e6816ea61f821d6a9a7a6d970941f" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-part6.html"
[[ "$(sha "$STAGE/pages/newco-part7.html")" == "ab7c5bdabb6faf5e94f00287ca8f17c0a2f2abc4613919c55d78cc9ceb9c8bf0" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-part7.html"
[[ "$(sha "$STAGE/pages/newco-part8.html")" == "8a4ff72811e354467e825c86d7aaeca34137b37560ebd03b26876ed6ab8859d3" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-part8.html"
[[ "$(sha "$STAGE/pages/newco-part9.html")" == "9e7ad0ade6772c313b2dc927d98555324a02710e04fcc8f9efab9daa20b50eba" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-part9.html"
[[ "$(sha "$STAGE/img/newco-report/p10/01_quickread_cn.png")" == "a226686b7001a03ebf59f88d52dbf7700c939f66ca53b2e6cb0a58fb8d812a24" ]] || die "OVERLAY_FILE_SHA_NOCHANGE img/newco-report/p10/01_quickread_cn.png"
[[ "$(sha "$STAGE/img/newco-report/p10/02_policy_matrix_cn.png")" == "81136001e8c2547a723790225ce100fcd558137fca91e1a0d774d27a7bceffb5" ]] || die "OVERLAY_FILE_SHA_NOCHANGE img/newco-report/p10/02_policy_matrix_cn.png"
[[ "$(sha "$STAGE/img/newco-report/p10/03_deal_counts_cn.png")" == "d5f499b276e41746c023382ea6d4edf5e985e78d1a6f03b40413706c0fc0bf3c" ]] || die "OVERLAY_FILE_SHA_NOCHANGE img/newco-report/p10/03_deal_counts_cn.png"
[[ "$(sha "$STAGE/pages/newco-part10.html")" == "d51cb990dc93892fec52369a165b1164436ee462ced19ff964fdb94ba0e22aff" ]] || die "OVERLAY_FILE_SHA_NOCHANGE pages/newco-part10.html"
echo OVERLAY_FILES_SHA_OK
if [[ "$DRY_RUN" == 1 ]]; then echo "DRY_RUN_OK ROOT=$ROOT (no files changed)"; FINISHED=1; exit 0; fi
[[ ! -e "$BK" ]] || die "BACKUP_EXISTS_NOCHANGE $BK"
mkdir -p "$BK/old/pages" || die "BACKUP_NOCHANGE"
chmod 700 "$BK" || true
cp -p "$ROOT/pages/newco-report.html" "$BK/old/pages/newco-report.html" || die "BACKUP_COPY_NOCHANGE"
[[ "$(sha "$BK/old/pages/newco-report.html")" == "dfffa1885726f1714ab3e6eee9c83bb453c8be3a6ee3ac96e69af13befc5a9f0" ]] || die "BACKUP_SHA_NOCHANGE"
cp -p "$ROOT/pages/newco-part6.html" "$BK/old/pages/newco-part6.html" || die "BACKUP_COPY_NOCHANGE"
[[ "$(sha "$BK/old/pages/newco-part6.html")" == "b0e2864e9dea49ef038638ee61247ded4299300b29c75db8dfc44091c5e29a55" ]] || die "BACKUP_SHA_NOCHANGE"
cp -p "$ROOT/pages/newco-part7.html" "$BK/old/pages/newco-part7.html" || die "BACKUP_COPY_NOCHANGE"
[[ "$(sha "$BK/old/pages/newco-part7.html")" == "a044ffe9ef5685042a754e8ed4721e9bbd6eb7efa00ee0fd17e5921796ab2c88" ]] || die "BACKUP_SHA_NOCHANGE"
cp -p "$ROOT/pages/newco-part8.html" "$BK/old/pages/newco-part8.html" || die "BACKUP_COPY_NOCHANGE"
[[ "$(sha "$BK/old/pages/newco-part8.html")" == "a2185683dfc4a35f567a92850c6846233eb33822eb3f4c19ecf8b5c2fe4f0fc1" ]] || die "BACKUP_SHA_NOCHANGE"
cp -p "$ROOT/pages/newco-part9.html" "$BK/old/pages/newco-part9.html" || die "BACKUP_COPY_NOCHANGE"
[[ "$(sha "$BK/old/pages/newco-part9.html")" == "ae29b555a50c0e3868384949941318b60810456e430338dd79376990ed84c31e" ]] || die "BACKUP_SHA_NOCHANGE"
{
echo '#!/bin/bash'
printf 'ROOT=%q\nBK=%q\n' "$ROOT" "$BK"
echo 'rc=0'
cat <<'RB'
cp -p "$BK/old/pages/newco-report.html" "$ROOT/pages/newco-report.html" && [[ "$(sha256sum "$ROOT/pages/newco-report.html" | awk '{print $1}')" == "dfffa1885726f1714ab3e6eee9c83bb453c8be3a6ee3ac96e69af13befc5a9f0" ]] || rc=1
RB
cat <<'RB'
cp -p "$BK/old/pages/newco-part6.html" "$ROOT/pages/newco-part6.html" && [[ "$(sha256sum "$ROOT/pages/newco-part6.html" | awk '{print $1}')" == "b0e2864e9dea49ef038638ee61247ded4299300b29c75db8dfc44091c5e29a55" ]] || rc=1
RB
cat <<'RB'
cp -p "$BK/old/pages/newco-part7.html" "$ROOT/pages/newco-part7.html" && [[ "$(sha256sum "$ROOT/pages/newco-part7.html" | awk '{print $1}')" == "a044ffe9ef5685042a754e8ed4721e9bbd6eb7efa00ee0fd17e5921796ab2c88" ]] || rc=1
RB
cat <<'RB'
cp -p "$BK/old/pages/newco-part8.html" "$ROOT/pages/newco-part8.html" && [[ "$(sha256sum "$ROOT/pages/newco-part8.html" | awk '{print $1}')" == "a2185683dfc4a35f567a92850c6846233eb33822eb3f4c19ecf8b5c2fe4f0fc1" ]] || rc=1
RB
cat <<'RB'
cp -p "$BK/old/pages/newco-part9.html" "$ROOT/pages/newco-part9.html" && [[ "$(sha256sum "$ROOT/pages/newco-part9.html" | awk '{print $1}')" == "ae29b555a50c0e3868384949941318b60810456e430338dd79376990ed84c31e" ]] || rc=1
RB
cat <<'RB'
rm -f "$ROOT/img/newco-report/p10/01_quickread_cn.png" "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png" "$ROOT/img/newco-report/p10/03_deal_counts_cn.png" "$ROOT/pages/newco-part10.html" "$ROOT/pages/newco-report.html.new" "$ROOT/pages/newco-part6.html.new" "$ROOT/pages/newco-part7.html.new" "$ROOT/pages/newco-part8.html.new" "$ROOT/pages/newco-part9.html.new" "$ROOT/img/newco-report/p10/01_quickread_cn.png.new" "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png.new" "$ROOT/img/newco-report/p10/03_deal_counts_cn.png.new" "$ROOT/pages/newco-part10.html.new" || rc=1
rmdir "$ROOT/img/newco-report/p10" 2>/dev/null || true
if [[ "$rc" == 0 ]]; then echo ROLLBACK_OK; else echo ROLLBACK_FAILED; fi
exit "$rc"
RB
} > "$BK/rollback.sh" || die "ROLLBACK_WRITE_NOCHANGE"
chmod +x "$BK/rollback.sh" || die "ROLLBACK_WRITE_NOCHANGE"
echo "BACKUP_OK $BK"
echo "ROLLBACK_CMD bash $BK/rollback.sh"
CHANGED=1
mkdir "$ROOT/img/newco-report/p10" || rb mkdir
if [[ -d "$ROOT/img/newco-report/p9" ]]; then
 chmod --reference="$ROOT/img/newco-report/p9" "$ROOT/img/newco-report/p10" || true
 chown --reference="$ROOT/img/newco-report/p9" "$ROOT/img/newco-report/p10" 2>/dev/null || true
fi
inst(){
 local p="$1" ref="$2"
 cp "$STAGE/$p" "$ROOT/$p.new" || rb "copy $p"
 chmod --reference="$ROOT/$ref" "$ROOT/$p.new" || rb "chmod $p"
 chown --reference="$ROOT/$ref" "$ROOT/$p.new" 2>/dev/null || true
 mv -f "$ROOT/$p.new" "$ROOT/$p" || rb "move $p"
}
ref=img/newco-report/p9/01_quickread_cn.png
[[ -f "$ROOT/$ref" ]] || ref=pages/newco-part9.html
inst img/newco-report/p10/01_quickread_cn.png "$ref"
ref=img/newco-report/p9/02_data_precedents_cn.png
[[ -f "$ROOT/$ref" ]] || ref=pages/newco-part9.html
inst img/newco-report/p10/02_policy_matrix_cn.png "$ref"
ref=img/newco-report/p9/03_cmc_timeline_cn.png
[[ -f "$ROOT/$ref" ]] || ref=pages/newco-part9.html
inst img/newco-report/p10/03_deal_counts_cn.png "$ref"
inst pages/newco-part10.html pages/newco-part9.html
inst pages/newco-part6.html pages/newco-part6.html
inst pages/newco-part7.html pages/newco-part7.html
inst pages/newco-part8.html pages/newco-part8.html
inst pages/newco-part9.html pages/newco-part9.html
inst pages/newco-report.html pages/newco-report.html
[[ "$(sha "$ROOT/pages/newco-report.html")" == "0add591ca9bb30d90b19bf8090ef4a071a069a1c2da003a4a5b341a5f9e1d06d" ]] || rb "postcopy_sha pages/newco-report.html"
[[ "$(sha "$ROOT/pages/newco-part6.html")" == "c95757d87387641e8d5cb51ae541677aa05e6816ea61f821d6a9a7a6d970941f" ]] || rb "postcopy_sha pages/newco-part6.html"
[[ "$(sha "$ROOT/pages/newco-part7.html")" == "ab7c5bdabb6faf5e94f00287ca8f17c0a2f2abc4613919c55d78cc9ceb9c8bf0" ]] || rb "postcopy_sha pages/newco-part7.html"
[[ "$(sha "$ROOT/pages/newco-part8.html")" == "8a4ff72811e354467e825c86d7aaeca34137b37560ebd03b26876ed6ab8859d3" ]] || rb "postcopy_sha pages/newco-part8.html"
[[ "$(sha "$ROOT/pages/newco-part9.html")" == "9e7ad0ade6772c313b2dc927d98555324a02710e04fcc8f9efab9daa20b50eba" ]] || rb "postcopy_sha pages/newco-part9.html"
[[ "$(sha "$ROOT/img/newco-report/p10/01_quickread_cn.png")" == "a226686b7001a03ebf59f88d52dbf7700c939f66ca53b2e6cb0a58fb8d812a24" ]] || rb "postcopy_sha img/newco-report/p10/01_quickread_cn.png"
[[ "$(sha "$ROOT/img/newco-report/p10/02_policy_matrix_cn.png")" == "81136001e8c2547a723790225ce100fcd558137fca91e1a0d774d27a7bceffb5" ]] || rb "postcopy_sha img/newco-report/p10/02_policy_matrix_cn.png"
[[ "$(sha "$ROOT/img/newco-report/p10/03_deal_counts_cn.png")" == "d5f499b276e41746c023382ea6d4edf5e985e78d1a6f03b40413706c0fc0bf3c" ]] || rb "postcopy_sha img/newco-report/p10/03_deal_counts_cn.png"
[[ "$(sha "$ROOT/pages/newco-part10.html")" == "d51cb990dc93892fec52369a165b1164436ee462ced19ff964fdb94ba0e22aff" ]] || rb "postcopy_sha pages/newco-part10.html"
echo POSTCOPY_SHA_OK
allok=1
live(){
 local p="$1" want="$2" got tmp
 tmp=$(mktemp) || { echo "LIVE_DIFF $p mktemp"; allok=0; return 0; }
 curl -fsS --retry 2 --max-time 30 -o "$tmp" "$SITE/$p?nc=$RANDOM$$" || true
 got=$(sha "$tmp")
 rm -f "$tmp"
 if [[ "$got" == "$want" ]]; then echo "LIVE_OK $p"; else echo "LIVE_DIFF $p got=$got want=$want"; allok=0; fi
}
live pages/newco-report.html 0add591ca9bb30d90b19bf8090ef4a071a069a1c2da003a4a5b341a5f9e1d06d
live pages/newco-part6.html c95757d87387641e8d5cb51ae541677aa05e6816ea61f821d6a9a7a6d970941f
live pages/newco-part7.html ab7c5bdabb6faf5e94f00287ca8f17c0a2f2abc4613919c55d78cc9ceb9c8bf0
live pages/newco-part8.html 8a4ff72811e354467e825c86d7aaeca34137b37560ebd03b26876ed6ab8859d3
live pages/newco-part9.html 9e7ad0ade6772c313b2dc927d98555324a02710e04fcc8f9efab9daa20b50eba
live img/newco-report/p10/01_quickread_cn.png a226686b7001a03ebf59f88d52dbf7700c939f66ca53b2e6cb0a58fb8d812a24
live img/newco-report/p10/02_policy_matrix_cn.png 81136001e8c2547a723790225ce100fcd558137fca91e1a0d774d27a7bceffb5
live img/newco-report/p10/03_deal_counts_cn.png d5f499b276e41746c023382ea6d4edf5e985e78d1a6f03b40413706c0fc0bf3c
live pages/newco-part10.html d51cb990dc93892fec52369a165b1164436ee462ced19ff964fdb94ba0e22aff
[[ "$allok" == 1 ]] || rb live_verify
echo "DEPLOY_OK ROOT=$ROOT BACKUP=$BK"
echo "ROLLBACK_CMD bash $BK/rollback.sh"
FINISHED=1
exit 0
