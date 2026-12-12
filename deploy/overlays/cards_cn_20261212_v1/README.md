# CN deploy overlay: 2026-12-12 replacement card covers, v1

Replaces the mismatched homepage cards/covers of DFNB9, 4X3, NLRP3 and SABCS on inlightbio.cn with the watercolor / blue-system covers from therasik-inlight PR #178 (main 81dedf6). Mechanism figures stay inside the article bodies.

overlay_cards_cn_20261212_v1.tar.gz = the 90 site files changed between the live CN state therasik-inlight dfbe758 (PR #177) and main 81dedf6. Built with the gated builder therasik-inlight deploy/build_overlay.sh (card gate PASS 4/4, report and montages in gate/); tools/ and deploy/ (build tooling, not site content) were then removed from the file list.

Deploy script: deploy_cards_cn_20261212_v1.sh (jsDelivr, pinned commit, gcore first; sha256 check; backup + rollback.sh; byte-for-byte verify; keeps the previous live checks and adds: new cover filenames referenced on the homepage, new images 200, no [待确认] on the 4 pages, sitemap entries).

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
