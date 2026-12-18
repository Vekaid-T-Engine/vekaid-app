#!/usr/bin/env python3
"""Check offline asset provenance and export integrity, not Apple approval."""
import argparse,hashlib,json,sys,tempfile,shutil,subprocess,zipfile
from pathlib import Path
from PIL import Image
import numpy as np
from generate import W,H,PANELS,background
p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--archive',type=Path);p.add_argument('--negative',action='store_true');a=p.parse_args()
r=a.root;m=json.loads((r/'export/manifest.json').read_text());index=json.loads((r/'source/index.json').read_text())
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
assert m['source_index_sha256']==sha(r/'source/index.json')
assert index['source_commit']==m['source_commit']
assert sha(r/'art/titanium.png')==m['background_sha256']
assert sha(r/'art/render_phones.py')==m['render_script_sha256']
for n,h in m['fonts_sha256'].items():assert sha(r/'fonts'/n)==h
indexed={e['path']:e['sha256'] for e in index['images']}
assert len(m['panels'])==len(PANELS)==7
assert len({x['output_sha256'] for x in m['panels']})==7
assert len({x['render_sha256'] for x in m['panels']})==7
if a.archive:
 assert sha(a.archive)=='9830ab95800587aa3172a0f360b2b19e5e0939bd7894ba08550a1279a539b302'
 print('PASS: original simulator archive SHA-256')
for i,f in enumerate(m['panels']):
 n=f['source'];h=f['source_sha256'];assert n==PANELS[i][1]
 assert sha(r/'source'/n)==h==indexed[n]
 with Image.open(r/'source'/n) as im:im.load();assert im.mode=='RGB' and im.size==(W,H)
 if a.archive:
  with zipfile.ZipFile(a.archive) as z:assert hashlib.sha256(z.read(n)).hexdigest()==h
 render=r/'render'/f'{i+1:02d}-phone.png'
 assert sha(render)==f['render_sha256']
 with Image.open(render) as im:
  im.load();assert im.mode=='RGBA' and im.size==(W,H)
  assert im.getchannel('A').getextrema()==(0,255) and im.getchannel('A').getbbox()
 path=r/'export'/f['file'];assert sha(path)==f['output_sha256']
 with Image.open(path) as im:im.load();assert im.mode=='RGB' and im.format=='PNG' and im.size==(W,H)
 for x0,y0,x1,y1 in f['headline_boxes']+f['subtitle_boxes']:assert 0<=x0<x1<=W and 0<=y0<y1<=H
 assert f['headline_boxes'][0][3]<f['headline_boxes'][1][1]<f['subtitle_boxes'][0][1]
 print('PASS',f['file'],f['output_sha256'][:16],'source, render, export, text bounds')
if a.negative:
 with tempfile.TemporaryDirectory() as td:
  t=Path(td);shutil.copytree(r/'source',t/'source');n=PANELS[0][1]
  f=t/'source'/n;f.write_bytes(f.read_bytes()+b'x')
  proc=subprocess.run([sys.executable,str(r/'generate.py'),'--root',str(t)],capture_output=True,text=True)
  assert proc.returncode!=0 and 'Capture hash mismatch' in proc.stderr and not (t/'export').exists()
  print('PASS: modified native screenshot rejected before creating any export')
print('PASS: 7 original captures, 7 distinct Blender renders, 7 distinct RGB PNGs 1206x2622, all text bounds; no Apple approval implied.')
