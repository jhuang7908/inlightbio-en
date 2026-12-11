# CN deploy overlay: 2026-12-11 four supplementary articles, v3

Supersedes deploy/overlays/supp4_cn_20261211_v2/ and deploy/overlays/supp4_cn_20261211/. Do not run those earlier overlays.

overlay_supp4_cn_20261211_v3.tar.gz is the files changed between live base therasik-inlight 67d2e4a and main a9b666c54cb7f780dbd370a54893f1ca61ef77d5 (PR #176), plus img/w-20261216-6b1f2a90_fig_zh_v2_web.webp.

- Homepage science list order: PE w-20261216-6b1f2a90, then DFNB9, then 4X3.
- PE mechanism figure stays the approved v2.
- DFNB9 and 4X3 card summaries are the lead paragraphs, not the bare label 导语：.

The deploy script downloads only via jsDelivr pinned to this overlay's files merge commit (gcore first), checks sha256, backs up overwritten files, writes rollback.sh, verifies byte-for-byte, and checks live pages including that the homepage lead science item is PE, the PE page references v2, and the DFNB9 and 4X3 homepage summaries are not just 导语. Prints DEPLOY_OK on success.

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1

SUPERSEDED by deploy/overlays/supp4_cn_20261211_v4/. Do not run this overlay.
