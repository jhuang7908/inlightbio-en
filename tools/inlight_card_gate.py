#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""InLight pre-deploy card/cover gate.

Fails (exit 1) when a homepage card image or cover does not belong to the published house style.
It is meant to run BEFORE any overlay tarball is built or any EN publish is pushed.

What it checks, per new item (science card or deal/conference cover):
  1. cover field   : the file the card/cover field points to is not a mechanism figure, a paper figure,
                     a source-paper diagram (name patterns) and is not the same file as the article's mech figure.
  2. geometry      : science cards 8:5 (1.60), deal covers 2:1 (2.00), +-0.02.
  3. colour spec   : science -> science_card_spec_v1 (check_science_color), deal -> deal_cover_spec_v1 (check_color).
  4. text          : tesseract finds <=2 clear English words; dark-neutral line-art share <= 0.5% (charts, flow diagrams, KM curves).
  5. neighbours    : mean Lab dE00 to the two newest published neighbours of the same column <= 9 (reported either way).
It also writes a montage (new image between its live neighbours, in homepage card proportions) to --out.

Usage
  inlight_card_gate.py --site cn --repo /path/to/therasik-inlight --ids ID1,ID2 --out /tmp/gate
  inlight_card_gate.py --site en --repo /path/to/inlightbio-en --new-since origin/main --out /tmp/gate
  --ids       explicit item ids (CN science: catalog id; CN deal: article slug; EN science: slug; EN news: slug)
  --new-since git ref: every item whose cover path differs from that ref's homepage listing is checked
  --recent N  check the N newest items of each column
Exit code 0 = PASS, 1 = FAIL, 2 = usage / discovery error.
"""
import argparse, json, os, re, subprocess, sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SPEC_DIR = os.path.join(HERE, 'inlight_color_spec')
if not os.path.isdir(SPEC_DIR):
    SPEC_DIR = '/workspace/inlight_color_spec'
sys.path.insert(0, SPEC_DIR)
import colorlib  # noqa: E402
import check_science_color as sci  # noqa: E402

BAD_NAME = re.compile(r'(_mech|mech_|_fig_|_fig\.|/figs?/|consort|nejm|_paper|_source|_src_|flowchart|_chart|_km_|survival)', re.I)
ASPECT = {'science': (1.60, 0.02), 'deal': (2.00, 0.02)}
MAX_WORDS = 2
MAX_DARK_NEUTRAL = 0.005
MAX_NEIGHBOUR_DE = 9.0

def read_text(path):
    with open(path, encoding='utf8') as f:
        return f.read()

def git_show(repo, ref, rel):
    r = subprocess.run(['git', '-C', repo, 'show', '%s:%s' % (ref, rel)], capture_output=True)
    return r.stdout.decode('utf8') if r.returncode == 0 else None

# ---------------------------------------------------------------- discovery
def parse_cn(index_html, weekly_deals_js):
    """Return {'science': [item...], 'deal': [item...]} in homepage order. item = dict(id, cover, mech, title)."""
    out = {'science': [], 'deal': []}
    i = index_html.find('const CAT=')
    if i >= 0:
        cat, _ = json.JSONDecoder().raw_decode(index_html[i + len('const CAT='):])
        for a in cat:
            out['science'].append(dict(id=a['id'], cover=a.get('card_img', ''), mech=a.get('mech_img', ''), title=a.get('t', '')))
    j = index_html.find('DEAL_ART_V7=')
    art = {}
    if j >= 0:
        art, _ = json.JSONDecoder().raw_decode(index_html[j + len('DEAL_ART_V7='):])
    if weekly_deals_js:
        d = json.loads(weekly_deals_js[weekly_deals_js.find('=') + 1:].strip().rstrip(';'))
        for x in d.get('deals', []):
            url = x.get('url', '')
            m = re.search(r'/pages/article/([^/]+)\.html', url)
            if not m:
                continue
            cov = art.get(x.get('t', ''), '')
            if cov:
                out['deal'].append(dict(id=m.group(1), cover=cov, mech='', title=x.get('t', '')))
    return out

def parse_en(science_html, news_html):
    out = {'science': [], 'deal': []}
    for m in re.finditer(r'<a class="scover" href="/science/([^/"]+)/"[^>]*><img[^>]*src="([^"]+)"', science_html):
        out['science'].append(dict(id=m.group(1), cover=m.group(2).lstrip('/'), mech='', title=m.group(1)))
    k = news_html.find('window.NEWS=')
    if k >= 0:
        news, _ = json.JSONDecoder().raw_decode(news_html[k + len('window.NEWS='):])
        for n in news:
            if n.get('img'):
                out['deal'].append(dict(id=n['slug'], cover='img/deals/' + n['img'], mech='', title=n.get('t', '')))
    return out

def discover(site, repo, ref=None):
    def rd(rel):
        if ref:
            return git_show(repo, ref, rel)
        p = os.path.join(repo, rel)
        return read_text(p) if os.path.exists(p) else None
    if site == 'cn':
        idx = rd('index.html')
        wd = rd('content/weekly_deals.js')
        if idx is None:
            return None
        return parse_cn(idx, wd)
    sci_html, news_html = rd('science/index.html'), rd('news/index.html')
    if sci_html is None or news_html is None:
        return None
    return parse_en(sci_html, news_html)

# ---------------------------------------------------------------- metrics
def mean_lab(path):
    im = Image.open(path).convert('RGB')
    a = np.array(im).astype(np.float32) / 255
    return cv2.cvtColor(a, cv2.COLOR_RGB2Lab).reshape(-1, 3).mean(0)

def dark_neutral_share(path):
    im = Image.open(path).convert('RGB')
    a = np.array(im).astype(np.float32) / 255
    lab = cv2.cvtColor(a, cv2.COLOR_RGB2Lab).reshape(-1, 3)
    L, A, B = lab.T
    C = np.hypot(A, B)
    return float(((L < 60) & (C < 10)).mean())

def ocr_words(path):
    im = Image.open(path).convert('L')
    w, h = im.size
    s = 3 if w < 1200 else 2 if w < 2000 else 1
    im = im.resize((w * s, h * s))
    tmp = '/tmp/_gate_ocr_%d.png' % os.getpid()
    im.save(tmp)
    try:
        r = subprocess.run(['tesseract', tmp, '-', '--psm', '11', 'tsv'], capture_output=True, text=True)
    except FileNotFoundError:
        return None
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    words = []
    for line in r.stdout.splitlines()[1:]:
        f = line.split('\t')
        if len(f) >= 12 and f[11].strip():
            try:
                conf = float(f[10])
            except ValueError:
                continue
            if conf >= 70 and re.fullmatch(r'[A-Za-z]{3,}', f[11].strip()):
                words.append(f[11].strip())
    return words

def deal_check(path):
    spec = json.load(open(os.path.join(SPEC_DIR, 'deal_cover_spec_v1.json')))
    t, tol = spec['target'], spec['tolerances']
    s = colorlib.stats(colorlib.load_lab(path)[1], k=0)
    fails, nums = [], {}
    de = colorlib.de00(t['mean_lab'], s['mean_lab'])
    nums['mean_dE00'] = round(de, 2)
    if de > tol['mean_dE00_max']:
        fails.append('mean_dE00 %.2f > %s' % (de, tol['mean_dE00_max']))
    for k in t['fractions']:
        v = 100 * (s['fractions'][k] - t['fractions'][k])
        nums['frac_' + k + '_pp'] = round(v, 2)
        if abs(v) > tol['fraction_abs_max_pp']:
            fails.append('frac_%s %+.1fpp beyond +-%s' % (k, v, tol['fraction_abs_max_pp']))
    if s['blue_hue_pct']:
        v = s['blue_hue_pct']['50'] - t['blue_hue_pct']['50']
        nums['blue_hue_median_deg'] = round(v, 2)
        if abs(v) > tol['blue_hue_median_abs_max_deg']:
            fails.append('blue_hue_median %+.1f deg' % v)
        v = s['blue_chroma_pct']['50'] - t['blue_chroma_pct']['50']
        nums['blue_chroma_median'] = round(v, 2)
        if abs(v) > tol['blue_chroma_median_abs_max']:
            fails.append('blue_chroma_median %+.1f' % v)
    return fails, nums

def science_check(path):
    spec = json.load(open(os.path.join(SPEC_DIR, 'science_card_spec_v1.json')))
    m = sci.metrics(path)
    # documented webp-encoding allowance: re-encoding a passing PNG to webp moves a*/b* medians by ~0.02-0.2
    # and colored share by ~0.003; the spec edges are the min/max of the published pool, so pad them slightly.
    pad = {'colored_share': 0.005, 'a_median': 0.10, 'b_median': 0.10}
    for k, v in pad.items():
        lo, hi = spec['ranges'][k]
        spec['ranges'][k] = [lo - v, hi + v]
    fails = sci.evaluate(spec, m)
    nums = dict(bg_rgb=m['bg_rgb'], colored_share=m['colored_share'], a_median=m['a_median'], b_median=m['b_median'], hue_peak_bin=m['hue_peak_bin'])
    return fails, nums

PLACEHOLDER = re.compile(r'(\[待确认\]|\[Pending Confirmation\]|\[TODO|\[待补|\[TBD\]|<b>\[待)', re.I)

def page_path(site, kind, item_id):
    if site == 'cn':
        return 'pages/article/%s.html' % item_id
    return ('science/%s/index.html' if kind == 'science' else 'news/%s/index.html') % item_id

def stem(name):
    n = os.path.basename(name).split('?')[0]
    n = re.sub(r'\.(webp|jpg|jpeg|png)$', '', n)
    return re.sub(r'_web$', '', n)

def page_checks(site, kind, item, repo):
    """Article page: og:image is the card/cover, deal covers sit above the mech figure, no internal placeholders."""
    out = []
    rel = page_path(site, kind, item['id'])
    path = os.path.join(repo, rel)
    if not os.path.exists(path):
        return [('article_page', False, 'missing ' + rel)]
    h = read_text(path)
    m = re.search(r'property="og:image" content="([^"]+)"', h)
    og = stem(m.group(1)) if m else None
    out.append(('og_image_is_cover', bool(og) and og == stem(item['cover']), 'og:image=%s cover=%s' % (og, stem(item['cover']))))
    if kind == 'deal':
        imgs = [stem(x) for x in re.findall(r'<img[^>]*src="[^"]*(?:/img/pal/deals/|/img/deals/)[^"]*"', h) and re.findall(r'<img[^>]*src="([^"]*(?:/img/pal/deals/|/img/deals/)[^"]*)"', h)]
        first_ok = bool(imgs) and imgs[0] == stem(item['cover']) and not BAD_NAME.search(imgs[0])
        out.append(('page_first_image_is_cover', first_ok, 'body images in order: %s' % imgs[:3]))
    ph = PLACEHOLDER.findall(h)
    out.append(('no_internal_placeholders', not ph, 'found %s' % ph[:3] if ph else 'none'))
    return out

def check_item(kind, item, mech_names, neighbours, repo, relroot, site='cn'):
    """Returns dict(id, cover, result, checks=[(name, ok, detail)])."""
    cover = item['cover']
    path = os.path.join(repo, cover)
    res = dict(id=item['id'], kind=kind, cover=cover, checks=[])
    def add(name, ok, detail):
        res['checks'].append(dict(name=name, ok=bool(ok), detail=detail))
    # 1 cover field
    bad = BAD_NAME.search(cover)
    same = item.get('mech') and os.path.basename(item['mech']).split('_web')[0] == os.path.basename(cover).split('_web')[0]
    add('cover_field', not bad and not same, 'cover=%s%s' % (cover, ' [name looks like mech/paper figure: %s]' % bad.group(0) if bad else '') + (' [same file as mech_img]' if same else ''))
    if not os.path.exists(path):
        add('file_exists', False, 'missing ' + path)
        res['result'] = 'FAIL'
        return res
    im = Image.open(path)
    w, h = im.size
    ar = w / h
    want, tol = ASPECT[kind]
    add('aspect', abs(ar - want) <= tol, '%dx%d ar=%.3f want %.2f+-%.2f' % (w, h, ar, want, tol))
    fails, nums = (science_check(path) if kind == 'science' else deal_check(path))
    add('colour_spec_' + ('science_card_v1' if kind == 'science' else 'deal_cover_v1'), not fails, json.dumps(nums) + ('' if not fails else ' FAIL: ' + '; '.join(fails)))
    words = ocr_words(path)
    if words is None:
        add('no_text_ocr', False, 'tesseract not installed')
    else:
        add('no_text_ocr', len(words) <= MAX_WORDS, '%d clear words %s' % (len(words), words[:6]))
    dn = dark_neutral_share(path)
    add('no_line_art_diagram', dn <= MAX_DARK_NEUTRAL, 'dark-neutral share %.4f (limit %.3f)' % (dn, MAX_DARK_NEUTRAL))
    ml = mean_lab(path)
    des = []
    for nb in neighbours:
        npth = os.path.join(repo, nb['cover'])
        if os.path.exists(npth):
            des.append((nb['id'], round(float(colorlib.de00(ml.tolist(), mean_lab(npth).tolist())), 2)))
    if des:
        add('neighbour_tone', all(d <= MAX_NEIGHBOUR_DE for _, d in des), 'dE00 vs live neighbours %s (limit %.0f)' % (des, MAX_NEIGHBOUR_DE))
    else:
        add('neighbour_tone', True, 'n/a (no unselected live neighbour in this column; colour spec still applies)')
    for name, ok, detail in page_checks(site, kind, item, repo):
        add(name, ok, detail)
    res['result'] = 'PASS' if all(c['ok'] for c in res['checks']) else 'FAIL'
    return res

# ---------------------------------------------------------------- montage
def montage(repo, site, kind, item, neighbours, out):
    cw = 420
    cells = [(('NEW  ' + item['id'])[:48], os.path.join(repo, item['cover']))] + [(('live ' + n['id'])[:48], os.path.join(repo, n['cover'])) for n in neighbours]
    ims = []
    for lab, p in cells:
        if os.path.exists(p):
            im = Image.open(p).convert('RGB')
            ims.append((lab, im.resize((cw, int(im.height * cw / im.width)), Image.LANCZOS)))
    if not ims:
        return None
    H = max(i.height for _, i in ims) + 46
    c = Image.new('RGB', (len(ims) * (cw + 12) + 12, H), (255, 255, 255))
    d = ImageDraw.Draw(c)
    try:
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
    except Exception:
        f = ImageFont.load_default()
    x = 12
    for lab, im in ims:
        c.paste(im, (x, 8))
        d.rectangle([x, 8, x + cw - 1, 8 + im.height - 1], outline=(190, 190, 190))
        d.text((x, im.height + 14), lab, fill=(20, 20, 20), font=f)
        x += cw + 12
    p = os.path.join(out, 'gate_%s_%s_%s.png' % (site, kind, re.sub(r'[^A-Za-z0-9_.-]', '_', item['id'])))
    c.save(p)
    return p

# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--site', required=True, choices=['cn', 'en'])
    ap.add_argument('--repo', required=True)
    ap.add_argument('--ids', default='')
    ap.add_argument('--new-since', dest='since', default='')
    ap.add_argument('--recent', type=int, default=0)
    ap.add_argument('--out', default='/tmp/inlight_gate_out')
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    os.makedirs(a.out, exist_ok=True)
    cur = discover(a.site, repo)
    if not cur or not (cur['science'] or cur['deal']):
        print('GATE ERROR: cannot discover cards in', repo, file=sys.stderr)
        return 2
    targets = []
    ids = [x for x in a.ids.split(',') if x]
    base = discover(a.site, repo, a.since) if a.since else None
    for kind in ('science', 'deal'):
        lst = cur[kind]
        basemap = {x['id']: x['cover'] for x in (base or {}).get(kind, [])}
        for pos, it in enumerate(lst):
            sel = it['id'] in ids or (a.since and basemap.get(it['id']) != it['cover']) or (a.recent and pos < a.recent)
            if sel:
                targets.append((kind, pos, it))
    if not targets:
        print('GATE: nothing selected (no --ids match / no changed covers). PASS (vacuous).')
        return 0
    results, montages = [], []
    selected_ids = set(t[2]['id'] for t in targets)
    for kind, pos, it in targets:
        lst = cur[kind]
        neigh = [x for x in lst if x['id'] not in selected_ids and x['id'] != it['id']]
        # the two nearest published neighbours (prefer older than the item, else any)
        older = [x for x in lst[pos + 1:] if x['id'] not in selected_ids]
        neigh = (older + [x for x in neigh if x not in older])[:2]
        r = check_item(kind, it, set(), neigh, repo, '', a.site)
        mp = montage(repo, a.site, kind, it, neigh, a.out)
        r['montage'] = mp
        results.append(r)
    failed = [r for r in results if r['result'] != 'PASS']
    if a.json:
        print(json.dumps(results, indent=1, ensure_ascii=False))
    else:
        for r in results:
            print('[%s] %s %s  %s' % (r['result'], a.site.upper(), r['kind'], r['id']))
            print('       cover: ' + r['cover'])
            for c in r['checks']:
                print('       %s %-26s %s' % ('ok ' if c['ok'] else 'BAD', c['name'], c['detail']))
            if r.get('montage'):
                print('       montage: ' + r['montage'])
        print('GATE RESULT: %s  (%d checked, %d failed)' % ('FAIL' if failed else 'PASS', len(results), len(failed)))
    with open(os.path.join(a.out, 'gate_%s_report.json' % a.site), 'w', encoding='utf8') as f:
        json.dump(results, f, indent=1, ensure_ascii=False)
    return 1 if failed else 0

if __name__ == '__main__':
    sys.exit(main())
