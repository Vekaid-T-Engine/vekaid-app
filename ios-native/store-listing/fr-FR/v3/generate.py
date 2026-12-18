#!/usr/bin/env python3
"""VEKAID V3 — Titanium Campaign. Photographic-style original 3D phone renders with exact app textures."""
import argparse,hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
W,H=1206,2622
PANELS=[
 ('accueil','01-Accueil.png',('PRENEZ','DE L’AVANCE.'),'Missions, compétences et veille\nréunies dans VEKAID.','left',225,(162,183)),
 ('missions','02-Travail.png',('GARDEZ','LE CAP.'),'Retrouvez vos priorités.\nReprenez vos missions.','right',120,(174,225)),
 ('academie','03-Academie.png',('APPRENEZ.','PROGRESSEZ.'),'Des fiches, des parcours,\ndes exercices à pratiquer.','left',119,(175,178)),
 ('preuves','08-Registre-preuves-Git.png',('VALORISEZ','VOS ACQUIS.'),'Conservez vos preuves de compétences.','left',1845,(154,179)),
 ('veille','11-Veille-Sources.png',('RESTEZ','À LA PAGE.'),'Retrouvez votre veille tech\net les sources à consulter.','center',120,(174,190)),
 ('studio','23-Studio.png',('DE L’IDÉE','AU PROJET.'),'Organisez vos créations\navec le Studio VEKAID.','right',120,(176,185)),
 ('invite','42-Compte-Invite.png',('À VOUS','DE JOUER.'),'Explorez VEKAID sans compte.','center',112,(170,205)),
]
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def background(i,ribbon):
 x=(np.arange(W,dtype=np.float32)[None,:]+W*i)/W;y=np.arange(H,dtype=np.float32)[:,None]/H
 # Continuous titanium-colored illumination: same x coordinates across every tile.
 bright=(.48+.48*np.cos(1.48*x-.9))**2
 wave=np.exp(-((y-(.50+.10*np.sin(x*1.35)))/.30)**2)
 glow=np.exp(-((y-.36)/.27)**2)*(.25+.75*bright)
 light=np.exp(-((y-.93)/.36)**2)*(.25+.75*bright)
 grain=np.sin(x*W*1.37+y*H*2.17)*np.cos(y*H*1.63-x*W*.92)*1.1
 # Metallic tonal field, brighter in the middle to outline device.
 c=[]
 for base, a,b,e in [(9,28,25,11),(13,42,38,19),(21,60,58,27)]:
  c.append(np.clip(base+wave*a+glow*b+light*e+grain,0,255))
 im=Image.fromarray(np.stack(c,axis=-1).astype('uint8'),'RGB').convert('RGBA')
 p=ribbon.crop((i*W,0,(i+1)*W,H));p.putalpha(p.getchannel('A').point(lambda v:round(v*.70)));im.alpha_composite(p)
 d=ImageDraw.Draw(im);d.arc((-520,350,1800,2670),205,330,fill='#435B74',width=2)
 d.arc((-580,290,1860,2730),213,325,fill='#2F4359',width=2)
 # title top is shadowed separately in composer; continuous background not opaque title card.
 return im
def fit(font,path,text,size,maxw):
 while size>40:
  f=ImageFont.truetype(str(path),size)
  if f.getlength(text)<=maxw:return f,size
  size-=1
 raise ValueError('title not fit')
def draw_run(canvas,text,path,size,y,align,gradient=False,margin=80,maxw=1046):
 f,size=fit(None,path,text,size,maxw);width=f.getlength(text)
 x=margin if align=='left' else (W-margin-width if align=='right' else (W-width)/2)
 # actual text masks (not outlined artificial shapes) for a metallic typographic highlight
 m=Image.new('L',(W,H));d=ImageDraw.Draw(m);d.text((round(x),y),text,font=f,fill=255,anchor='lt')
 box=m.getbbox();assert box and box[0]>=0 and box[2]<=W and box[1]>=0 and box[3]<=H
 if gradient:
  yy=np.arange(H,dtype=np.float32)[:,None]
  t=np.clip((yy-box[1])/max(1,box[3]-box[1]),0,1)
  top=np.array([239,248,255.],dtype=np.float32);bottom=np.array([125,184,241.],dtype=np.float32)
  line=(top[None,:]*(1-t)+bottom[None,:]*t).astype('uint8')
  rgb=np.repeat(line[:,None,:],W,axis=1)
  layer=Image.fromarray(rgb,'RGB').convert('RGBA');layer.putalpha(m);canvas.alpha_composite(layer)
 else:
  layer=Image.new('RGBA',(W,H),(244,247,252,0));layer.putalpha(m);canvas.alpha_composite(layer)
 return box,size
def subtitle(canvas,text,path,y,align,maxw=1020):
 d=ImageDraw.Draw(canvas);size=43
 while max(ImageFont.truetype(str(path),size).getlength(s) for s in text.splitlines())>maxw:size-=1
 f=ImageFont.truetype(str(path),size);boxes=[]
 for j,s in enumerate(text.splitlines()):
  w=f.getlength(s);x=84 if align=='left' else W-84-w if align=='right' else (W-w)/2
  yy=y+j*round(size*1.36);d.text((round(x),yy),s,font=f,fill='#D4E1F1',anchor='lt')
  b=d.textbbox((round(x),yy),s,font=f,anchor='lt');assert b[0]>=0 and b[2]<=W and b[3]<=H;boxes.append(b)
 return boxes
def compose(i,root,ribbon,logo):
 slug,src,headline,sub,align,y,sizes=PANELS[i];canvas=background(i,ribbon)
 phone=Image.open(root/'render'/f'{i+1:02d}-phone.png').convert('RGBA')
 assert phone.size==(W,H)
 # Zoom into the hardware on five panels so the navigation bar isn't the repeated focal point.
 zoom={0:1.10,1:1.11,2:1.16,4:1.12,5:1.06}.get(i,1.0)
 if zoom!=1.0:
  nw,nh=round(W*zoom),round(H*zoom)
  phone=phone.resize((nw,nh),Image.Resampling.LANCZOS)
  dx=round((W-nw)/2);dy=round(-950*(zoom-1))
  canvas.alpha_composite(phone,(dx,dy))
 else:canvas.alpha_composite(phone)
 # Cinematic shading of text area only. The physical screen remains visible and unmodified by overlay.
 yy=np.arange(H,dtype=np.float32)
 if i==3:
  fade=np.clip((yy-1700)/500,0,1)**1.35*240
 else:
  fade=np.clip((825-yy)/825,0,1)**1.55*125
 shade=Image.new('RGBA',(W,H),(4,7,12,0));shade.putalpha(Image.fromarray(np.repeat(fade.astype('uint8')[:,None],W,axis=1),'L'));canvas.alpha_composite(shade)
 bold=root/'fonts/BarlowCondensed_700Bold.ttf';italic=root/'fonts/BarlowCondensed_700Bold_Italic.ttf';reg=root/'fonts/Manrope_400Regular.ttf'
 if i==0:
  mark=logo.copy().convert('RGBA');mark.thumbnail((82,82),Image.Resampling.LANCZOS);canvas.alpha_composite(mark,(80,67));d=ImageDraw.Draw(canvas)
  f=ImageFont.truetype(str(root/'fonts/Manrope_700Bold.ttf'),38)
  d.text((175,101),'V E K A I D',fill='#D9E7F5',font=f,anchor='lm')
 b1,s1=draw_run(canvas,headline[0],bold,sizes[0],y,align)
 b2,s2=draw_run(canvas,headline[1],italic,sizes[1],b1[3]+7,align,gradient=True)
 sb=subtitle(canvas,sub,reg,b2[3]+45,align)
 return canvas.convert('RGB'),dict(headline=' '.join(headline),subtitle=sub.replace('\n',' '),headline_boxes=[b1,b2],subtitle_boxes=sb,source=src,source_sha256=sha(root/'source'/src),render_sha256=sha(root/'render'/f'{i+1:02d}-phone.png'),alignment=align,phone_composition_zoom=zoom)
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--only',type=int);a=p.parse_args()
 root=a.root
 idx=json.loads((root/'source/index.json').read_text());indexed={x['path']:x['sha256'] for x in idx['images']}
 for _,n,*_ in PANELS:
  if sha(root/'source'/n)!=indexed[n]:raise ValueError('Capture hash mismatch: '+n)
  with Image.open(root/'source'/n) as im:assert im.mode=='RGB' and im.size==(W,H)
 r=Image.open(root/'art/titanium.png').convert('RGBA').resize((W*7,H),Image.Resampling.LANCZOS)
 logo=Image.open(root/'source/brand.png');out=root/'export';out.mkdir(exist_ok=True)
 manifest=dict(version='V3 Titanium Campaign',locale='fr-FR',source_commit=idx['source_commit'],source_target=idx['target'],source_index_sha256=sha(root/'source/index.json'),background_sha256=sha(root/'art/titanium.png'),render_script_sha256=sha(root/'art/render_phones.py'),fonts_sha256={f.name:sha(f) for f in (root/'fonts').glob('*.ttf')},panels=[])
 preview=Image.new('RGB',(7*280+8*10,629),'#10141C')
 for i,(slug,*_) in enumerate(PANELS):
  if a.only is not None and i!=a.only:continue
  im,d=compose(i,root,r,logo);name=f'{i+1:02d}-{slug}.png';path=out/name;im.save(path,compress_level=4);d.update(file=name,size=[W,H],mode='RGB',output_sha256=sha(path));manifest['panels'].append(d)
  preview.paste(im.resize((280,609),Image.Resampling.LANCZOS),(10+i*290,10));print('COMPOSED',name,flush=True)
 if a.only is None:
  (out/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
  preview.save(root/'VEKAID-AppStore-V3-Apercu.jpg',quality=95)
if __name__=='__main__':main()
