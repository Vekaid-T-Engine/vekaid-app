#!/usr/bin/env python3
"""Offline release asset checks, not App Review approval."""
import argparse,hashlib,json,sys,tempfile,shutil,subprocess,zipfile
from pathlib import Path
from PIL import Image
import numpy as np
from generate import W,H,bg
p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--archive',type=Path);p.add_argument('--negative',action='store_true');a=p.parse_args()
r=a.root; m=json.loads((r/'export/manifest.json').read_text()); index=json.loads((r/'source/index.json').read_text())
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
assert m['source_index_sha256']==sha(r/'source/index.json')
assert index['source_commit']==m['source_commit']
assert sha(r/'art/titanium.png')==m['background_sha256']
assert sha(r/'source/brand.png')==m['logo_sha256']
for n,h in m['fonts_sha256'].items(): assert sha(r/'fonts'/n)==h
indexed={e['path']:e['sha256'] for e in index['images']}
for n,h in m['source'].items():
 assert sha(r/'source'/n)==h==indexed[n]
 with Image.open(r/'source'/n) as im: assert im.mode=='RGB' and im.size==(W,H);im.load()
 if a.archive:
  with zipfile.ZipFile(a.archive) as z: assert hashlib.sha256(z.read(n)).hexdigest()==h
assert len(m['panels'])==7
for i,f in enumerate(m['panels']):
 path=r/'export'/f['file'];assert sha(path)==f['output_sha256']
 with Image.open(path) as im:
  im.load();assert im.mode=='RGB' and im.format=='PNG' and im.size==(W,H)
 for x0,y0,x1,y1 in f['headline_boxes']:assert 0<=x0<x1<=W and 0<=y0<y1<=H
 for layer in f['layers']:
  assert layer['source'] in m['source']
  if layer['crop']:
   x0,y0,x1,y1=layer['crop'];assert 0<=x0<x1<=W and 0<=y0<y1<=H
  if layer['kind']=='crop':assert not any(layer['clip'])
  if any(layer['clip']):assert i in (0,5) and layer['kind']=='device' # intentionally off canvas
 print('PASS',f['file'],'sha256',f['output_sha256'][:16], 'titles and actual crops')
art=Image.open(r/'art/titanium.png').convert('RGBA').resize((W*7,H),Image.Resampling.LANCZOS)
seams=[]
for i in range(6):
 left=np.array(bg(i,art).convert('RGB'))[:,-1,:].astype(float);right=np.array(bg(i+1,art).convert('RGB'))[:,0,:].astype(float)
 delta=abs(left-right); avg=float(delta.mean()); mx=float(delta.max()); seams.append([round(avg,3),mx]);assert avg<4
print('PASS: 6 panoramic seams (mean/max RGB delta on bare background):',seams)
if a.negative:
 with tempfile.TemporaryDirectory() as td:
  t=Path(td)
  shutil.copytree(r/'source',t/'source')
  n=next(iter(m['source']))
  f=t/'source'/n;f.write_bytes(f.read_bytes()+b'x')
  proc=subprocess.run([sys.executable,str(r/'generate.py'),'--root',str(t)],capture_output=True,text=True)
  assert proc.returncode!=0 and 'Capture hash mismatch' in proc.stderr and not (t/'export').exists()
  print('PASS: tampered source rejected before output creation (exit',proc.returncode,')')
print('PASS: authentic captures, 7 RGB 1206x2622 PNGs, title bounds, uncut isolated cards, and intentional hero/device edge crops.')
