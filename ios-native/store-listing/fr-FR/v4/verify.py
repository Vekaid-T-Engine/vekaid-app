#!/usr/bin/env python3
"""Check offline asset provenance and export integrity, not Apple approval."""
import argparse,hashlib,json,sys,tempfile,shutil,subprocess,zipfile
from pathlib import Path
from PIL import Image
import numpy as np
from generate import W,H,PANELS,bg,decor,compose
p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--archive',type=Path);p.add_argument('--negative',action='store_true');p.add_argument('--v2-background',type=Path);a=p.parse_args()
r=a.root;m=json.loads((r/'export/manifest.json').read_text());index=json.loads((r/'source/index.json').read_text())
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
assert m['source_index_sha256']==sha(r/'source/index.json')
assert index['source_commit']==m['source_commit']
assert sha(r/'art/titanium.png')==m['background_sha256']=='843fb7398883fc044240bddc33e015ef7787af179cca291545a1a53ca6e93f18'
if a.v2_background:assert sha(a.v2_background)==m['background_sha256']
print('PASS: identical V2 titanium artwork, pinned SHA-256')
assert sha(r/'art/render_phones.py')==m['render_script_sha256']
for n,h in m['fonts_sha256'].items():assert sha(r/'fonts'/n)==h
indexed={e['path']:e['sha256'] for e in index['images']}
assert len(m['panels'])==len(PANELS)==7
assert len({x['output_sha256'] for x in m['panels']})==7
assert len({x['render_sha256'] for x in m['panels']})==7
if a.archive:
 assert sha(a.archive)=='9830ab95800587aa3172a0f360b2b19e5e0939bd7894ba08550a1279a539b302'
 print('PASS: original simulator archive SHA-256')
ribbon=Image.open(r/'art/titanium.png').convert('RGBA').resize((W*7,H),Image.Resampling.LANCZOS)
logo=Image.open(r/'source/brand.png')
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
 # Recompose from source and exact render, includes independent geometric assertion against device alpha.
 re,d=compose(i,r,ribbon,logo)
 with Image.open(path) as im:assert np.array_equal(np.asarray(re),np.asarray(im))
 # Contrast of text against the underlying original V2 background, conservatively across the full glyph boxes.
 back=bg(i,ribbon);decor(back,i)
 if i==3:
  yy=np.arange(H,dtype=np.float32);fade=np.clip((yy-1740)/580,0,1)**1.5*105
  sh=Image.new('RGBA',(W,H),(4,7,12,0));sh.putalpha(Image.fromarray(np.repeat(fade.astype('uint8')[:,None],W,axis=1),'L'));back.alpha_composite(sh)
 def lum(rgb):
  c=np.asarray(rgb,dtype=np.float32)/255
  c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
  return c@np.array([.2126,.7152,.0722])
 ratios=[]
 for boxes,fg in [(f['headline_boxes'],(244,247,250)),(f['subtitle_boxes'],(214,222,233))]:
  for box in boxes:
   l=lum(back.crop(tuple(box)).convert('RGB'));ratio=float((lum(fg)+.05)/(l.max()+.05));ratios.append(ratio)
 assert min(ratios)>=4.5,(i,min(ratios))
 print('PASS',f['file'],f['output_sha256'][:16],f'pixel equality, title/device separation; minimum text contrast {min(ratios):.2f}:1')
if a.negative:
 with tempfile.TemporaryDirectory() as td:
  t=Path(td);shutil.copytree(r/'source',t/'source');n=PANELS[0][1]
  f=t/'source'/n;f.write_bytes(f.read_bytes()+b'x')
  proc=subprocess.run([sys.executable,str(r/'generate.py'),'--root',str(t)],capture_output=True,text=True)
  assert proc.returncode!=0 and 'Capture hash mismatch' in proc.stderr and not (t/'export').exists()
  print('PASS: modified native screenshot rejected before creating any export')
print('PASS: 7 original captures, 7 distinct Blender renders, 7 distinct RGB PNGs 1206x2622, all text bounds; no Apple approval implied.')
