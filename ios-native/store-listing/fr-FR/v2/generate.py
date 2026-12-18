#!/usr/bin/env python3
"""VEKAID Titanium Editorial. Compose real screenshots, with no redrawn app interface."""
from pathlib import Path
import math, json, hashlib, argparse
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter

W,H=1206,2622
PANELS=[
 ('accueil','Vos missions,\nvos compétences,\nvotre veille.',('01-Accueil.png',)),
 ('missions','Chaque mission\ncompte.',('02-Travail.png','01-Accueil.png')),
 ('academie','Apprenez.\nPassez à la pratique.',('15-Academy-Parcours-Cloud.png','03-Academie.png')),
 ('preuves','Documentez\nvos preuves.',('08-Registre-preuves-Git.png','27-Academie-Defilement.png')),
 ('veille','Une veille\nsourcée.',('11-Veille-Sources.png',)),
 ('studio','Préparez vos\nprojets créatifs.',('23-Studio.png',)),
 ('invite','Commencez\nsans compte.',('42-Compte-Invite.png',)),
]
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def mask(size,r):
 m=Image.new('L',size);ImageDraw.Draw(m).rounded_rectangle((0,0,size[0]-1,size[1]-1),radius=r,fill=255);return m
def typography(canvas, text, font, *,pos=(88,208),size=110,color='#F4F7FA',maxw=1030,leading=1.04):
 d=ImageDraw.Draw(canvas); p=ImageFont.truetype(str(font),size)
 while max(p.getlength(s) for s in text.splitlines())>maxw:
  size-=1; p=ImageFont.truetype(str(font),size)
 x,y=pos
 boxes=[]
 for j,s in enumerate(text.splitlines()):
  yy=round(y+j*size*leading); d.text((x,yy),s,font=p,fill=color,anchor='lt')
  b=d.textbbox((x,yy),s,font=p,anchor='lt'); assert b[0]>=0 and b[2]<=W and b[3]<=H
  boxes.append(b)
 return boxes
def logo_lockup(canvas,logo,font, pos, color):
 x,y=pos; l=logo.copy().convert('RGBA');l.thumbnail((80,80),Image.Resampling.LANCZOS)
 # The actual brand mark, not a drawn substitute.
 canvas.alpha_composite(l,(x,y)); d=ImageDraw.Draw(canvas); f=ImageFont.truetype(str(font),35)
 d.text((x+87,y+40),'V E K A I D',fill=color,font=f,anchor='lm')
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
def shadow(canvas,obj,x,y,blur=34,strength=.75):
 layer=Image.new('L',canvas.size);layer.paste(obj.getchannel('A'),(x+10,y+28));layer=layer.filter(ImageFilter.GaussianBlur(blur)).point(lambda v:round(v*strength))
 sh=Image.new('RGBA',canvas.size);sh.putalpha(layer);canvas.alpha_composite(sh);canvas.alpha_composite(obj,(x,y))
def metal_frame(src, width, angle=0, crop=None, rad=66):
 # Hardware bezel is decorative; screen is always the exact original native image.
 src=src.crop(crop) if crop else src
 sw=width;sh=round(src.height*sw/src.width)
 b=18;w,h=sw+2*b,sh+2*b
 # brushed silver chamfer; narrow solid graphite inner edge
 a=np.linspace(0,1,w,dtype=np.float32)[None,:];v=np.linspace(0,1,h,dtype=np.float32)[:,None]
 reflection=.5+.5*np.cos(a*math.pi*3.1+v*1.7)
 colors=np.stack([52+reflection*103,66+reflection*112,87+reflection*117],axis=-1).astype('uint8')
 obj=Image.fromarray(colors,'RGB').convert('RGBA');obj.putalpha(mask((w,h),rad))
 d=ImageDraw.Draw(obj);d.rounded_rectangle((4,4,w-5,h-5),rad-4,outline='#D6E0EB',width=2)
 d.rounded_rectangle((9,9,w-10,h-10),rad-8,fill='#07080b')
 sc=src.resize((sw,sh),Image.Resampling.LANCZOS);obj.paste(sc,(b,b),mask(sc.size,rad-16))
 if angle:obj=obj.rotate(angle,Image.Resampling.BICUBIC,expand=True)
 return obj
def crop_card(src,box,w,angle=0,radius=43):
 # Actual screenshot pixels, cropped and isolated with a narrow border. No textual changes.
 c=src.crop(box);c=c.resize((w,round(c.height*w/c.width)),Image.Resampling.LANCZOS)
 pad=5; obj=Image.new('RGBA',(c.width+2*pad,c.height+2*pad));d=ImageDraw.Draw(obj)
 d.rounded_rectangle((0,0,obj.width-1,obj.height-1),radius=radius,fill='#8CA2BA')
 obj.paste(c,(pad,pad),mask(c.size,radius-4))
 if angle:obj=obj.rotate(angle,Image.Resampling.BICUBIC,expand=True)
 return obj
def decor(canvas, i):
 # Engraved thin independent arcs and small specular intersections, not interface controls.
 d=ImageDraw.Draw(canvas)
 if i in (1,3,4,5):
  rect=(-350,990,1550,2890)
  d.arc(rect,205,345,fill=(109,148,185,90),width=2)
  d.arc((-390,950,1590,2930),211,336,fill=(65,98,131,75),width=2)

def layout(i,imgs,logo,bold,regular,ribbon):
 slug,headline,names=PANELS[i];canvas=bg(i,ribbon); decor(canvas,i)
 detail=[]; fboxes=[]
 def title(pos=(88,185),size=110,color='#F4F7FA',maxw=1030):
  nonlocal fboxes;fboxes=typography(canvas,headline,bold,pos=pos,size=size,color=color,maxw=maxw)
 def device(name,w,angle,x,y,crop=None):
  obj=metal_frame(imgs[name],w,angle,crop)
  if x=='center':x=(W-obj.width)//2
  shadow(canvas,obj,x,y,blur=39)
  detail.append(dict(kind='device',source=name,crop=crop,angle=angle,position=[x,y],size=list(obj.size),clip=[max(0,-x),max(0,-y),max(0,x+obj.width-W),max(0,y+obj.height-H)]))
 def card(name,box,w,angle,x,y):
  o=crop_card(imgs[name],box,w,angle)
  if x=='center':x=(W-o.width)//2
  shadow(canvas,o,x,y,blur=33)
  detail.append(dict(kind='crop',source=name,crop=box,angle=angle,position=[x,y],size=list(o.size),clip=[max(0,-x),max(0,-y),max(0,x+o.width-W),max(0,y+o.height-H)]))
 if i==0:
  logo_lockup(canvas,logo,regular,(87,75),'#D5E1F0')
  # Large cropped hero: dock intentionally outside canvas.
  device(names[0],1000,-5,-16,730)
  title((88,218),105,maxw=1030)
 elif i==1:
  # No phone frame: primary mission list enlarged, action card lifted in front.
  title((88,170),112)
  card(names[0],(49,1170,1157,2048),958,-4,102,679)
  card(names[1],(51,1347,1156,1920),1010,3,68,1590)
 elif i==2:
  title((88,158),104)
  # Oversized course (no dock) and genuine review card as a separate close-up.
  card(names[0],(35,190,1171,2046),890,3,133,600)
  card(names[1],(48,1119,1158,1593),875,-4,45,2150)
 elif i==3:
  # Change reading rhythm: title anchored near bottom. Generous top for the real form.
  card(names[0],(28,330,1178,1430),1002,4,68,380)
  card(names[1],(48,711,1158,1185),1000,-4,80,1450)
  title((88,2045),111)
 elif i==4:
  title((88,145),124)
  # Two exact sections from the source rather than another phone.
  card(names[0],(49,402,1157,981),1040,-4,45,710)
  card(names[0],(49,1050,1157,1682),970,3,118,1440)
 elif i==5:
  # Dramatic large close-up of Studio and one cropped overlay. No device dock.
  title((88,168),104)
  device(names[0],1025,-6,-10,690)
 elif i==6:
  # Only full handset with real dock, deliberately smaller for contrast.
  title((88,145),117)
  device(names[0],825,2,214,670)
  card(names[0],(48,507,1158,1124),905,-3,44,1065)
 return canvas.convert('RGB'),dict(headline=headline.replace('\n',' '),headline_boxes=fboxes,layers=detail)
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).parent);p.add_argument('--preview',action='store_true');args=p.parse_args()
 root=args.root;src=root/'source';out=root/'export'
 idx=json.loads((src/'index.json').read_text()); index={e['path']:e for e in idx['images']}
 names=sorted({n for _,_,ns in PANELS for n in ns})
 # Fail closed before producing outputs.
 for n in names:
  if sha(src/n)!=index[n]['sha256']:raise ValueError('Capture hash mismatch: '+n)
  with Image.open(src/n) as im:assert im.mode=='RGB' and im.size==(W,H)
 out.mkdir(exist_ok=True)
 imgs={n:Image.open(src/n) for n in names}; logo=Image.open(src/'brand.png')
 bold=root/'fonts/Manrope_700Bold.ttf';reg=root/'fonts/Manrope_400Regular.ttf'
 art=root/'art/titanium.png'; r=Image.open(art).convert('RGBA').resize((W*len(PANELS),H),Image.Resampling.LANCZOS)
 manifest=dict(version='V2 Titanium Editorial',source_commit=idx['source_commit'],source_target=idx['target'],source_index_sha256=sha(src/'index.json'),background_sha256=sha(art),logo_sha256=sha(src/'brand.png'),fonts_sha256={bold.name:sha(bold),reg.name:sha(reg)},locale='fr-FR',source={n:sha(src/n) for n in names},panels=[])
 thumb=Image.new('RGB',(7*280+8*10,629),'#111318')
 for i,(slug,_,_) in enumerate(PANELS):
  im,d=layout(i,imgs,logo,bold,reg,r)
  name=f'{i+1:02d}-{slug}.png';p=out/name
  if not args.preview:
   im.save(p,compress_level=4);d.update(file=name,mode='RGB',size=[W,H],output_sha256=sha(p));manifest['panels'].append(d)
  thumb.paste(im.resize((280,609),Image.Resampling.LANCZOS),(10+i*290,10))
  print('composed',i+1,slug,flush=True)
 thumb.save(root/'VEKAID-AppStore-V2-Apercu.jpg',quality=95)
 if not args.preview:(out/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
if __name__=='__main__':main()
