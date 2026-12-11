# CN deploy overlay: 2026-12-10 homepage hero band compression

Shortens the homepage hero band on inlightbio.cn on desktop (>=769px) by adding a small CSS block before </head> in index.html. Phone (<=768px) unchanged. Leads, subscribe logic and illustration assets untouched.

overlay_cn_homepage_banner_20261210.tar.gz contains only index.html (web-root relative), taken from therasik-inlight main 893f76b (PR #171).

deploy_cn_homepage_banner_20261210.sh downloads the tar from this folder via jsDelivr (or takes a local tar path as $1), checks its sha256, checks the tar holds only index.html, backs up the current index.html to /root/inlight_backups_20261210_cn_banner/<timestamp>/index.html.bak, writes rollback.sh there, applies in place, verifies byte-for-byte, then curls https://inlightbio.cn/ and checks 200 plus the new hero CSS and the current lead hero/link. Deletes nothing.

Download source: the Aliyun CN server cannot reach raw.githubusercontent.com, so the script fetches the tar from jsDelivr pinned to commit 776a314b426c8bddcd5f0ad59b3a369e92c6980d (this overlay's merge commit), trying cdn.jsdelivr.net, then fastly.jsdelivr.net, then gcore.jsdelivr.net, each checked against the sha256 in SHA256SUMS.

Usage (Aliyun SWAS Cloud Assistant, root):
  cd /root && curl -fsSLO https://cdn.jsdelivr.net/gh/jhuang7908/inlightbio-en@<commit of the pin follow-up merge>/deploy/overlays/cn_homepage_banner_20261210/deploy_cn_homepage_banner_20261210.sh && bash deploy_cn_homepage_banner_20261210.sh

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
