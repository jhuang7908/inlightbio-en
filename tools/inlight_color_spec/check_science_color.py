#!/usr/bin/env python3
"""Check a science card against science_card_spec_v1.json.
Usage: check_science_color.py IMAGE [--spec PATH] [--json]
PASS exits 0. Metrics: mean background RGB (L*>=85 & C*<8), colored-pixel share (C*>=12),
a* median, b* median, 12-bin hue histogram of colored pixels (tolerance in the spec).
"""
import argparse, json, os, sys
import numpy as np, cv2
from PIL import Image

def metrics(path):
    im = Image.open(path).convert('RGB')
    rgb = np.array(im).reshape(-1, 3).astype(np.float32)
    bgr = cv2.cvtColor(np.array(im), cv2.COLOR_RGB2BGR)
    lab = cv2.cvtColor(bgr.astype(np.float32) / 255, cv2.COLOR_BGR2Lab).reshape(-1, 3)
    L, a, b = lab.T
    C = np.hypot(a, b)
    h = (np.degrees(np.arctan2(b, a)) + 360) % 360
    bg = (L >= 85) & (C < 8)
    col = C >= 12
    hist, _ = np.histogram(h[col], bins=12, range=(0, 360))
    hist = (hist / max(1, hist.sum())).astype(float)
    return dict(
        bg_rgb=[round(float(x), 1) for x in (rgb[bg].mean(0) if bg.any() else [float('nan')] * 3)],
        colored_share=round(float(col.mean()), 4),
        a_median=round(float(np.median(a)), 2),
        b_median=round(float(np.median(b)), 2),
        hue_hist=[round(float(x), 4) for x in hist],
        hue_peak_bin=int(hist.argmax()),
    )

def evaluate(spec, m):
    r = spec['ranges']
    tol = spec.get('tolerances', {})
    hue_pad = float(tol.get('hue_hist_abs_pad', 0.03))
    fails = []
    for k in ('colored_share', 'a_median', 'b_median'):
        lo, hi = r[k]
        if not (lo <= m[k] <= hi):
            fails.append(f'{k}={m[k]} not in [{lo}, {hi}]')
    for i in range(3):
        lo, hi = r[f'bg_rgb_{i}']
        if not (lo <= m['bg_rgb'][i] <= hi):
            fails.append(f'bg_rgb[{i}]={m["bg_rgb"][i]} not in [{lo}, {hi}]')
    for j in range(12):
        lo = r['hue_hist_min'][j] - hue_pad
        hi = r['hue_hist_max'][j] + hue_pad
        if not (lo <= m['hue_hist'][j] <= hi):
            fails.append(f'huebin{j}={m["hue_hist"][j]} not in [{lo:.3f}, {hi:.3f}]')
    return fails

def main():
    here = os.path.dirname(os.path.abspath(__file__))
    default_spec = os.path.join(here, 'science_card_spec_v1.json')
    if not os.path.exists(default_spec):
        default_spec = '/workspace/inlight_color_spec/science_card_spec_v1.json'
    ap = argparse.ArgumentParser()
    ap.add_argument('image')
    ap.add_argument('--spec', default=default_spec)
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()
    spec = json.load(open(a.spec))
    m = metrics(a.image)
    fails = evaluate(spec, m)
    rec = dict(image=a.image, metrics=m, fails=fails, result='PASS' if not fails else 'FAIL')
    if a.json:
        print(json.dumps(rec, indent=1, ensure_ascii=False))
    else:
        print(f"[{spec['version']}] {a.image}: {rec['result']}")
        print(f"  bg_rgb={m['bg_rgb']} colored_share={m['colored_share']} a_med={m['a_median']} b_med={m['b_median']}")
        print(f"  hue_hist={m['hue_hist']} peak_bin={m['hue_peak_bin']}")
        for x in fails:
            print('   -', x)
    sys.exit(0 if rec['result'] == 'PASS' else 1)

if __name__ == '__main__':
    main()
