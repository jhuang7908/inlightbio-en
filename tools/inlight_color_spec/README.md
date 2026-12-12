# InLight 交易速递 封面颜色规范 v1
- deal_cover_spec_v1.json：基准=2026-10-20 已发布封面（target），附 v4 交易卡片统计（仅参考，卡片构图不同不作为门槛）。CIELAB D65。
- 像素分类：红色强调 C*≥20 且 h≤60°或≥330°；背景 L*≥90 且 C*<8；其余为蓝：海军蓝 L*<45，中蓝 45–75，浅蓝 ≥75。
- 容差：均值ΔE00≤5；各类占比±5pp；蓝色色相中位±12°；蓝色彩度中位±5。
- 检查：python3 check_color.py IMG [--json]（PASS 退出码0）。
- 校色：python3 recolor_to_spec.py SRC REF OUT（非红像素做L*分位映射+按L*分箱套用基准彩度/色相；红章不动；拒绝覆盖已有文件）。


# InLight 科研卡片颜色规范 v1（science_card_spec_v1）
- 文件：`science_card_spec_v1.json`。基准=已发布网站科研卡片（2026-11-15 PR #115/#71 的 NeoVax、TROP2，以及 2026-11-08 现网 5 张 1600×1000 卡片）。不覆盖 `science_greenred_ref_v1.json`（2026-11-02 公众号时期的参考区间，当时注明待 Jing 批准；`check_color.py` 因无 deal 式 `target`/蓝色分类而不能检查它）。
- 规格尺寸：1600×1000（8:5，与 640×400 同比例）。
- 画风锁定：`inlight-image-style-lock` 科研固定提示词 + `style_refs/science/` 中恰好两张已批准参考图。生成后只跑一次 `science_recolor_v1.py`（只改纸色/必要时淡绿彩度，不改线稿；禁止跑第二次），再用 `check_science_color.py`。
- 指标：背景均值 RGB（L*≥85 且 C*<8）；彩色像素占比（C*≥12）；a* / b* 中位数；彩色像素 12 档色相直方图（容差 ±0.03）。区间为发布池 min–max 外加文档中的少量 pad。
- 检查：`python3 check_science_color.py IMG [--spec science_card_spec_v1.json] [--json]`（PASS 退出码 0）。
- 校色：`python3 science_recolor_v1.py IN OUT`（拒绝覆盖已有文件；每张只跑一次）。

## science_fig_spec_v1（文章机制图，不是首页卡片）

- 文件：`science_fig_spec_v1.json`。不覆盖 `science_card_spec_v1.json` 或 `science_greenred_ref_v1.json`。
- 适用对象：站点文章里的 WeeklyMech 机制图（1280×790；标题带、三步图标与深绿色箭头、主图面板、两条橙色标注、右侧三张数据卡、两行脚注）。
- 硬身份：纸色背景落在已发布池区间；b* 中位数 7.18–7.48（已发布图均为 7.33，来自固定 V.BG）。禁止对已合成完的机制图再跑 `science_recolor_v1.py`。
- 检查：`python3 check_science_color.py IMG --spec science_fig_spec_v1.json`。
- 彩色占比下限放宽到 0.16：主图疏密会随选题变化；未合成的扁平 v1 仍会在纸色 / b* 上失败。
