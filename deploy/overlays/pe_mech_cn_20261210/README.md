# CN deploy overlay: 2026-12-10 PE-lipid article mechanism figure v2

Replaces the watercolor figure on inlightbio.cn/pages/article/w-20261216-6b1f2a90.html with the classic labeled mechanism infographic. Approved by Jing.

Files (from therasik-inlight main 67d2e4a, PR #172):
- w-20261216-6b1f2a90_fig_zh_v2_web.webp -> <webroot>/img/ (new file, 1280x790; v1 kept)
- w-20261216-6b1f2a90.html -> <webroot>/pages/article/ (only change: figure src _v1_web.webp -> _v2_web.webp)

deploy_pe_mech_cn_20261210.sh refuses to run unless the live article is the expected pre-change version (or already this version), downloads both files via jsDelivr pinned to this overlay's files merge commit 86284e2139cf425df861dacb568a54759b4872dd (gcore.jsdelivr.net first, then cdn, then fastly), checks sha256, backs up every overwritten file to /root/inlight_backups_20261210_cn_pemech/<timestamp>/, writes rollback.sh there, installs, verifies byte-for-byte, then curls the live article (expects the v2 reference) and the webp (expects 200). Echoes DEPLOY_OK on success. Deletes nothing.

Usage (Aliyun SWAS Cloud Assistant, root):
  cd /root && curl -fsSLO https://gcore.jsdelivr.net/gh/jhuang7908/inlightbio-en@<commit of the pin follow-up merge>/deploy/overlays/pe_mech_cn_20261210/deploy_pe_mech_cn_20261210.sh && bash deploy_pe_mech_cn_20261210.sh

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
