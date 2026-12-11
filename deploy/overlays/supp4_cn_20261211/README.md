# CN deploy overlay: 2026-12-11 four supplementary articles

overlay_supp4_cn_20261211.tar.gz = the 102 files needed to publish the 2026-12-11 supplementary batch on the live CN web root:
- content/articles/{w-20261207-9611b4342a,w-20261207-535259bddb}.{json,md} + images (DFNB9 AAV gene therapy; 4X3 CAR-T science 解读)
- pages/article/deal-nlrp3-bms-kiniksa.html, pages/article/conf-sabcs-sactmt-tnbc.html + deal/conf images (NLRP3 deals; SABCS sac-TMT)
- the full-site rebuild from build_pages.py: all pages/article/*.html, content/site_articles.js, published.json, latest.json, search_index.json, weekly_deals.js, feed.xml, sitemap.xml, index.html (catalog block only; DEALS block unchanged)
- img/w-20261216-6b1f2a90_fig_zh_v2_web.webp + its page re-pointed to the approved PE v2 mechanism figure (so the rebuild does not regress it)

Source: therasik-inlight main ef8ee1ff846531b22795aeac70fc80fd20c1c815 (PR #173 + PE-figure fix PR #174). 21 new files, 81 overwritten, none deleted.

deploy_supp4_cn_20261211.sh downloads the tarball ONLY via jsDelivr pinned to this overlay's files merge commit (gcore.jsdelivr.net first, then cdn, then fastly; never raw.githubusercontent), checks sha256, backs up every overwritten file to /root/inlight_backups_supp4_20261211_cn/<timestamp>/, writes rollback.sh there, extracts onto the web root, verifies every file byte-for-byte, curls the live URLs (expects 200 and the PE v2 figure reference), and prints DEPLOY_OK. Deletes nothing.

Usage (Aliyun SWAS Cloud Assistant, as root):
  bash deploy_supp4_cn_20261211.sh

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1

SUPERSEDED by deploy/overlays/supp4_cn_20261211_v2/. Do not run this overlay.
