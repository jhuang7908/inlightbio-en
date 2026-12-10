# CN deploy overlay: 2026-12-10 three articles (Ribo–Sobi siRNA, ulefnersen FUSION, PE lipid science)

overlay_20261210_cn.tar.gz = the 100 files changed between therasik-inlight 189a787 and main 8626b0d (PR #169): 78 modified, 22 new, none deleted.
deploy_cn_20261210_inplace.sh overlays the tar onto the live web root (default /www/wwwroot/inlightbio_cn_rel_20261130_99685ff_v1), backs up overwritten files first, verifies every file byte-for-byte, and writes rollback.sh in the backup dir (/root/inlight_backups_20261210_cn/<timestamp>/). Deletes nothing.

Usage (on the server): bash deploy_cn_20261210_inplace.sh overlay_20261210_cn.tar.gz
