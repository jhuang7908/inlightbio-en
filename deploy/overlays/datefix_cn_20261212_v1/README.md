# CN deploy overlay: 2026-12-12 PE brief 生成日期 fix, v1

Fixes the PE lipid brief (pages/article/w-20261216-6b1f2a90.html) showing 生成日期 2026-12-16 (future; the planned issue date) instead of 2026-12-10 (actual publish day, CN PR #169 8626b0d). Also JSON-LD datePublished/dateModified, index.html CAT gen_date, published.json, search_index.json, sitemap lastmod. Slug/URL unchanged.

overlay_datefix_cn_20261212_v1.tar.gz = the 77 site files changed between the live CN state therasik-inlight c5c85c0 and main 69f5392 (PR #180). 72 of them are article pages whose only change is the search_index cache-bust ?v=. Tooling (AUTOMATION.md, build_pages.py, tests/) is not shipped.

Card gate: no covers changed (build gate "nothing selected", vacuous PASS); tools/inlight_card_gate.py --site cn --recent 4 = PASS 8/8, reports and montages in gate/.

Deploy script: deploy_datefix_cn_20261212_v1.sh (jsDelivr, pinned commit, gcore first; sha256 check; backup + rollback.sh; byte-for-byte verify; checks the new date live, other article pages only cache-bust, sitemap complete and count unchanged, PE still lead/feature).
Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
