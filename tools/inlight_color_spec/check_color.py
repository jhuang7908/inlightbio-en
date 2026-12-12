#!/usr/bin/env python3
"""Usage: check_color.py IMAGE [--spec deal_cover_spec_v1.json] [--json]"""
import sys,json,os,argparse
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from colorlib import *
ap=argparse.ArgumentParser();ap.add_argument('image');ap.add_argument('--spec',default=os.path.join(os.path.dirname(os.path.abspath(__file__)),'deal_cover_spec_v1.json'));ap.add_argument('--json',action='store_true')
a=ap.parse_args(); sp=json.load(open(a.spec)); t=sp['target']; tol=sp['tolerances']
s=stats(load_lab(a.image)[1],k=0); r={'image':a.image,'checks':[]}
def add(n,v,lim):r['checks'].append(dict(name=n,value=round(v,2),limit=lim,ok=bool(abs(v)<=lim)))
r['mean_lab']=s['mean_lab'];add('mean_dE00',de00(t['mean_lab'],s['mean_lab']),tol['mean_dE00_max'])
for k in t['fractions']:add('frac_'+k+'_pp',100*(s['fractions'][k]-t['fractions'][k]),tol['fraction_abs_max_pp'])
if s['blue_hue_pct']:
    add('blue_hue_median_deg',s['blue_hue_pct']['50']-t['blue_hue_pct']['50'],tol['blue_hue_median_abs_max_deg'])
    add('blue_chroma_median',s['blue_chroma_pct']['50']-t['blue_chroma_pct']['50'],tol['blue_chroma_median_abs_max'])
r['fractions']=s['fractions'];r['result']='PASS' if all(c['ok'] for c in r['checks']) else 'FAIL'
if a.json:print(json.dumps(r,indent=1))
else:
    print(a.image,'mean Lab',s['mean_lab'])
    for c in r['checks']:print(f"  {'OK ' if c['ok'] else 'BAD'} {c['name']:26s} {c['value']:+8.2f}  (|x|<={c['limit']})")
    print('RESULT:',r['result'])
sys.exit(0 if r['result']=='PASS' else 1)
