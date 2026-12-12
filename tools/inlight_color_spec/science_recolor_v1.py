#!/usr/bin/env python3
"""Science-card tone pass (v1). Usage: python3 science_recolor_v1.py IN OUT

Keeps the drawing; only adjusts paper tone and, if needed, pale-green wash
strength to the published inlightbio.com/cn science-card pool from 2026-11-08
and 2026-11-15 (PR #115 / #71).

- Target paper ≈ RGB (250.8, 247.0, 240.3)
- Slight b* warmth on non-red pixels
- Wash chroma is boosted only when colored-pixel share (C*>=12) is below 0.10,
  and is capped so share does not exceed 0.18
- Red accent (C*>=20 and hue<=60 or >=330) is left almost unchanged
- Run once; never twice. Refuses to overwrite an existing OUT.
"""
import os, sys
import numpy as np, cv2
from PIL import Image

TARGET_BG = np.array([250.8, 247.0, 240.3], dtype=np.float32)
PAPER_BLEND = 0.65
WARM_B = 0.35
SHARE_FLOOR = 0.10
SHARE_CAP = 0.18
WASH_GAIN_MAX = 1.18

def is_red(a, b):
    C = np.hypot(a, b)
    h = (np.degrees(np.arctan2(b, a)) + 360) % 360
    return (C >= 20) & ((h <= 60) | (h >= 330))

def _lab_from_rgb(rgb):
    bgr = cv2.cvtColor(np.clip(rgb, 0, 255).astype(np.uint8), cv2.COLOR_RGB2BGR)
    return cv2.cvtColor(bgr.astype(np.float32) / 255, cv2.COLOR_BGR2Lab)

def _rgb_from_lab(lab):
    bgr = cv2.cvtColor(lab.astype(np.float32), cv2.COLOR_Lab2BGR)
    return cv2.cvtColor(np.clip(bgr * 255 + 0.5, 0, 255).astype(np.uint8), cv2.COLOR_BGR2RGB)

def _colored_share(lab):
    C = np.hypot(lab[..., 1], lab[..., 2])
    return float((C >= 12).mean())

def recolor(src, dst):
    if os.path.exists(dst):
        raise SystemExit('refuse overwrite ' + dst)
    rgb = np.array(Image.open(src).convert('RGB')).astype(np.float32)
    lab = _lab_from_rgb(rgb)
    L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    C = np.hypot(a, b)
    red = is_red(a, b)
    paper = (L >= 85) & (C < 8) & (~red)
    out = rgb.copy()
    if paper.any():
        cur = rgb[paper].mean(0)
        delta = (TARGET_BG - cur) * PAPER_BLEND
        near = (L >= 80) & (C < 12) & (~red)
        out[near] = np.clip(out[near] + delta, 0, 255)

    lab2 = _lab_from_rgb(out)
    L2, a2, b2 = lab2[..., 0], lab2[..., 1], lab2[..., 2]
    C2 = np.hypot(a2, b2)
    red2 = is_red(a2, b2)
    b2 = np.where(red2, b2, b2 + WARM_B)
    lab2 = np.stack([L2, a2, b2], -1)

    share = _colored_share(lab2)
    gain = 1.0
    if share < SHARE_FLOOR:
        # find a gain that lifts share toward the floor without crossing SHARE_CAP
        wash = (C2 >= 6) & (C2 < 22) & (~red2)
        for g in np.linspace(1.02, WASH_GAIN_MAX, 9):
            h = np.arctan2(b2, a2)
            Cn = np.where(wash, C2 * g, C2)
            trial = np.stack([L2, Cn * np.cos(h), Cn * np.sin(h)], -1)
            s = _colored_share(trial)
            if s <= SHARE_CAP:
                gain, share = g, s
            if s >= SHARE_FLOOR:
                break
        if gain > 1.0:
            h = np.arctan2(b2, a2)
            wash = (C2 >= 6) & (C2 < 22) & (~red2)
            Cn = np.where(wash, C2 * gain, C2)
            a2 = Cn * np.cos(h)
            b2 = Cn * np.sin(h)
            a2 = np.where(red2, lab2[..., 1], a2)
            b2 = np.where(red2, lab2[..., 2], b2)
            lab2 = np.stack([L2, a2, b2], -1)

    Image.fromarray(_rgb_from_lab(lab2)).save(dst)

if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('Usage: science_recolor_v1.py IN OUT')
    recolor(sys.argv[1], sys.argv[2])
    print('wrote', sys.argv[2])
