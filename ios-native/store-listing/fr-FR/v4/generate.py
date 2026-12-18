#!/usr/bin/env python3
"""VEKAID V4 — Graphite. Original V2 background and neutral black iPhone-style renders."""
import argparse,hashlib,json,math
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
W,H=1206,2622
PANELS=[
 ('accueil','01-Accueil.png',('Votre travail.','Votre progression.'),'Missions, compétences et veille.\nTout au même endroit.','left',214,110),
 ('missions','02-Travail.png',('Gardez le contrôle','de vos missions.'),'Retrouvez vos priorités et les prochaines actions.','left',155,108),
 ('academie','03-Academie.png',('Apprenez à','votre rythme.'),'Des parcours, des fiches et des exercices.','left',155,116),
 ('preuves','08-Registre-preuves-Git.png',('Vos acquis,','preuves à l’appui.'),'Documentez vos compétences.','left',2055,111),
 ('veille','11-Veille-Sources.png',('L’essentiel de','la veille tech.'),'Suivez les actualités et retrouvez leurs sources.','left',155,116),
 ('studio','23-Studio.png',('De l’idée','à la création.'),'Préparez vos projets dans le Studio VEKAID.','left',155,116),
 ('invite','42-Compte-Invite.png',('Découvrez VEKAID','sans compte.'),'Explorez l’application en mode invité.','left',155,107),
]
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def bg(i,ribbon):
 x=(np.arange(W,dtype=np.float32)[None,:]+W*i)/W;y=np.arange(H,dtype=np.float32)[:,None]/H
 # A continuous slate-blue landscape with a brighter titanium field at selected intervals.
 g=(.5+.5*np.cos((x-1.6)*math.pi/1.53))**2.5
 pool=np.exp(-((y-.51)/.40)**2)
 sweep=np.exp(-((y-(.61+.115*np.sin(x*1.52)))/.20)**2)
 edge=np.exp(-((y-(.26+.024*np.sin(x*2.7)))/.24)**2)
 # Fine brushed texture, not digital speckle. Engraved arc is subtle and global.
 lines=(np.sin(y*H*math.pi/2.7)+np.sin(y*H*math.pi/5.9))*.55
 dot=((np.mod(x*W,52)<1.0)&(np.mod(y*H,52)<1.0))*7
 rad=np.sqrt(((x-3.1)*.52)**2+((y-.58)*2.1)**2)
 orbit=np.exp(-((rad-1.12)/.004)**2)*14+np.exp(-((rad-1.23)/.0025)**2)*8
 colors=[]
 for v,b,c,e in [(12,43,38,7),(16,57,51,10),(24,77,66,15)]:
  colors.append(np.clip(v+g*pool*b+sweep*c+edge*e+lines+dot+orbit,0,255))
 im=Image.fromarray(np.stack(colors,axis=-1).astype('uint8'),'RGB').convert('RGBA')
 # Same physical render for every card; render once then slice. No per-card resets.
 im.alpha_composite(ribbon.crop((i*W,0,(i+1)*W,H)))
 # Fade just top edge, as title area, leave sculpture visible further down.
 alpha=Image.fromarray(np.repeat((np.maximum(0,(.33-y)/.33)**1.6*165).astype('uint8'),W,axis=1),'L')
 wash=Image.new('RGBA',(W,H),(5,9,15,0));wash.putalpha(alpha);im.alpha_composite(wash)
 return im
def decor(canvas, i):
 # Engraved thin independent arcs and small specular intersections, not interface controls.
 d=ImageDraw.Draw(canvas)
 if i in (1,3,4,5):
  rect=(-350,990,1550,2890)
  d.arc(rect,205,345,fill=(109,148,185,90),width=2)
  d.arc((-390,950,1590,2930),211,336,fill=(65,98,131,75),width=2)


def text_lines(canvas,lines,path,size,y,align,color,leading=1.15,maxw=1036):
 font=ImageFont.truetype(str(path),size)
 while max(font.getlength(s) for s in lines)>maxw:
  size-=1; font=ImageFont.truetype(str(path),size)
 d=ImageDraw.Draw(canvas);boxes=[]
 for j,s in enumerate(lines):
  x=85 if align=='left' else (W-font.getlength(s))/2
  yy=round(y+j*size*leading);d.text((round(x),yy),s,font=font,fill=color,anchor='lt')
  b=d.textbbox((round(x),yy),s,font=font,anchor='lt');assert b[0]>=0 and b[2]<=W and b[3]<=H
  boxes.append(b)
 return boxes
def compose(i,root,ribbon,logo):
 slug,src,headline,sub,align,y,size=PANELS[i];canvas=bg(i,ribbon);decor(canvas,i)
 phone=Image.open(root/'render'/f'{i+1:02d}-phone.png').convert('RGBA');assert phone.size==(W,H)
 # Authentic recaptured 3D surfaces, unchanged blue/silver background. No decorative podium.
 zoom={0:1.04,1:1.05,2:1.09,4:1.06,5:1.04}.get(i,1.0)
 if zoom!=1:
  nw,nh=round(W*zoom),round(H*zoom);phone=phone.resize((nw,nh),Image.Resampling.LANCZOS)
  dx=round((W-nw)/2);dy=round(-780*(zoom-1))
 else:dx=dy=0
 dy+={0:80,1:95,4:70,5:75}.get(i,0)
 layer=Image.new('RGBA',(W,H));layer.alpha_composite(phone,(dx,dy))
 mask=Image.new('L',(W,H));mask.paste(layer.getchannel('A'),(12,28))
 sh=Image.new('RGBA',(W,H),(0,0,0,0));sh.putalpha(mask.filter(ImageFilter.GaussianBlur(34)).point(lambda a:round(a*.58)));canvas.alpha_composite(sh);canvas.alpha_composite(layer)
 # V2 backdrop remains visible with no V3 blue wash. A small bottom gradient only for the lower headline.
 if i==3:
  yy=np.arange(H,dtype=np.float32);fade=np.clip((yy-1740)/580,0,1)**1.5*105
  sh=Image.new('RGBA',(W,H),(4,7,12,0));sh.putalpha(Image.fromarray(np.repeat(fade.astype('uint8')[:,None],W,axis=1),'L'));canvas.alpha_composite(sh)
 bold=root/'fonts/Manrope_700Bold.ttf';reg=root/'fonts/Manrope_400Regular.ttf'
 if i==0:
  mark=logo.copy().convert('RGBA');mark.thumbnail((80,80),Image.Resampling.LANCZOS);canvas.alpha_composite(mark,(85,66));d=ImageDraw.Draw(canvas)
  f=ImageFont.truetype(str(bold),36);d.text((171,104),'V E K A I D',fill='#D5E1F0',font=f,anchor='lm')
 b=text_lines(canvas,headline,bold,size,y,align,'#F4F7FA')
 # The second hierarchy is regular weight, neutral silver rather than coloured gradient.
 sb=text_lines(canvas,sub.splitlines(),reg,45,b[-1][3]+43,align,'#D6DEE9',leading=1.38)
 # Detect real overlap between title bounding boxes and device silhouette.
 a=layer.getchannel('A')
 for x0,y0,x1,y1 in b+sb:
  assert a.crop((x0,y0,x1,y1)).getextrema()[1]<16, (i,'text overlaps phone')
 return canvas.convert('RGB'),dict(headline=' '.join(headline),subtitle=sub.replace('\n',' '),headline_boxes=b,subtitle_boxes=sb,source=src,source_sha256=sha(root/'source'/src),render_sha256=sha(root/'render'/f'{i+1:02d}-phone.png'),alignment=align,phone_composition_zoom=zoom,phone_bbox=a.getbbox())
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--only',type=int);a=p.parse_args()
 root=a.root;idx=json.loads((root/'source/index.json').read_text());indexed={x['path']:x['sha256'] for x in idx['images']}
 for _,n,*_ in PANELS:
  if sha(root/'source'/n)!=indexed[n]:raise ValueError('Capture hash mismatch: '+n)
  with Image.open(root/'source'/n) as im:assert im.mode=='RGB' and im.size==(W,H)
 r=Image.open(root/'art/titanium.png').convert('RGBA').resize((W*7,H),Image.Resampling.LANCZOS)
 logo=Image.open(root/'source/brand.png');out=root/'export';out.mkdir(exist_ok=True)
 manifest=dict(version='V4 Graphite',locale='fr-FR',source_commit=idx['source_commit'],source_target=idx['target'],source_index_sha256=sha(root/'source/index.json'),background_sha256=sha(root/'art/titanium.png'),render_script_sha256=sha(root/'art/render_phones.py'),fonts_sha256={f.name:sha(f) for f in (root/'fonts').glob('*.ttf')},panels=[])
 preview=Image.new('RGB',(7*280+8*10,629),'#10141C')
 for i,(slug,*_) in enumerate(PANELS):
  if a.only is not None and i!=a.only:continue
  im,d=compose(i,root,r,logo);name=f'{i+1:02d}-{slug}.png';path=out/name;im.save(path,compress_level=4);d.update(file=name,size=[W,H],mode='RGB',output_sha256=sha(path));manifest['panels'].append(d)
  preview.paste(im.resize((280,609),Image.Resampling.LANCZOS),(10+i*290,10));print('COMPOSED',name,flush=True)
 if a.only is None:
  (out/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
  preview.save(root/'VEKAID-AppStore-V4-Apercu.jpg',quality=95)
if __name__=='__main__':main()
