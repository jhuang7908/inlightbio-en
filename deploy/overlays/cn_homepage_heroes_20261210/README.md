# CN deploy overlay: 2026-12-10 homepage lead heroes

Replaces the two hardcoded homepage lead sections on inlightbio.cn:
- #week-feature-science: CAST (2026-11-25) -> PE lipid science brief (pages/article/w-20261216-6b1f2a90.html)
- #week-feature-deals: Reverse BD (2026-11-30) -> Ribo-Sobi siRNA option deal (pages/article/ribo-sobi-sirna-option.html)

overlay_cn_homepage_heroes_20261210.tar.gz contains only index.html (web-root relative), taken from therasik-inlight main fabc3c8 (PR #170).

deploy_cn_homepage_heroes_20261210.sh downloads the tar from this folder (or takes a local tar path as $1), checks its sha256, checks the tar holds only index.html, backs up the current index.html to /root/inlight_backups_20261210_cn_heroes/<timestamp>/index.html.bak, writes rollback.sh there, applies in place, verifies byte-for-byte, then curls https://inlightbio.cn/ and checks 200 plus both new hero titles and links. Deletes nothing.

Download source: the Aliyun CN server cannot reach raw.githubusercontent.com, so the script fetches the tar from jsDelivr pinned to commit 6e4e9a499a967bb6c85ebed7f14d078fb3e113c0 (PR #113), trying cdn.jsdelivr.net, then fastly.jsdelivr.net, then gcore.jsdelivr.net, each checked against the sha256 above.

Usage (Aliyun SWAS Cloud Assistant, root): download the script itself via jsDelivr pinned to the commit that contains the updated script (see PR for the jsDelivr mirror fix):
  cd /root && curl -fsSLO https://cdn.jsdelivr.net/gh/jhuang7908/inlightbio-en@<commit>/deploy/overlays/cn_homepage_heroes_20261210/deploy_cn_homepage_heroes_20261210.sh && bash deploy_cn_homepage_heroes_20261210.sh

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
