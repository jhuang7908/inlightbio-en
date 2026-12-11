# CN deploy overlay: 2026-12-11 four supplementary articles, v4

Supersedes deploy/overlays/supp4_cn_20261211_v3/ and earlier supp4 overlays. Do not run those.

overlay_supp4_cn_20261211_v4.tar.gz is the files changed between the original live base therasik-inlight 67d2e4a and main dfbe758a7d551a7392a6fc45906a105d48ddd77f (PR #177), plus img/w-20261216-6b1f2a90_fig_zh_v2_web.webp.

This version removes the bare bold 导语： label from the DFNB9 and 4X3 article bodies. PE stays the homepage lead science item, the PE page keeps the v2 mechanism figure, and the card summaries stay the lead paragraphs.

The deploy script downloads only via jsDelivr pinned to this overlay's files merge commit (gcore first), checks sha256, backs up overwritten files, writes rollback.sh, verifies byte-for-byte, and runs the previous live checks plus a check that neither DFNB9 nor 4X3 contains a bare 导语： line. Prints DEPLOY_OK on success.

Default web root: /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1
