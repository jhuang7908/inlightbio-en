# CN deploy overlay: 2026-12-11 four supplementary articles, v2

Supersedes deploy/overlays/supp4_cn_20261211/. Do not run the earlier overlay: it put DFNB9 first in the homepage science list and could not regenerate the approved PE v2 mechanism figure from source.

overlay_supp4_cn_20261211_v2.tar.gz is the files changed between live base therasik-inlight 67d2e4a and main c351c8865490b497670bf5b6da83a387d0871085 (PR #175), plus img/w-20261216-6b1f2a90_fig_zh_v2_web.webp.

- Homepage science list order (catalog published_order): PE w-20261216-6b1f2a90, then DFNB9 w-20261207-9611b4342a, then 4X3 w-20261207-535259bddb.
- PE catalog mech_image and markdown point at the approved v2 figure, so a rebuild keeps v2.
- Sitemap keeps the earlier standalone deal/conf URLs and adds the two new ones.

deploy_supp4_cn_20261211_v2.sh downloads the tarball only via jsDelivr pinned to this overlay's files merge commit (gcore first, then cdn, then fastly), checks sha256, backs up overwritten files, writes rollback.sh, verifies byte-for-byte, curls live pages, checks that the homepage lead science item is PE and that the PE page references the v2 image, and prints DEPLOY_OK.

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1

SUPERSEDED by deploy/overlays/supp4_cn_20261211_v3/. Do not run this overlay.
