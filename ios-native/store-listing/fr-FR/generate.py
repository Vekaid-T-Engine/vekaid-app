#!/usr/bin/env python3
"""Offline store screenshot compositor. No generated app UI, no network."""
import argparse, hashlib, json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W,H=1206,2622
PANELS=[
 ("01-Accueil.png", "Travaillez, apprenez,\nrestez informé.", "accueil", -2.0, None),
 ("02-Travail.png", "Pilotez vos\nmissions.", "missions", 1.8, None),
 ("03-Academie.png", "Développez vos\ncompétences.", "academie", -1.6, (48,1122,1158,1590)),
 ("08-Registre-preuves-Git.png", "Documentez\nvos preuves.", "preuves", 0.0, None),
 ("11-Veille-Sources.png", "Suivez votre\nveille tech.", "veille", 2.0, None),
 ("23-Studio.png", "Préparez vos\ncréations.", "studio", -1.8, None),
 ("42-Compte-Invite.png", "Explorez\nsans compte.", "invite", 0.0, None),
]
def digest(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def background(i):
    # All tiles sampled from the same analytic scene: no independently reset gradients.
    x=(np.arange(W,dtype=np.float32)[None,:]+i*W)/W
    y=np.arange(H,dtype=np.float32)[:,None]/H
    cy=.56+.12*np.sin(1.46*x-.7)+.035*np.cos(3.0*x)
    d=y-cy
    light=.16*np.exp(-((y-.50)/.48)**2)+.16*np.exp(-((x-3.1)/3.3)**2)*np.exp(-((y-.76)/.36)**2)
    band=np.exp(-(d/.080)**2)
    ridge=np.exp(-((d+.040)/.020)**2)
    glint=np.exp(-((d-.047)/.0048)**2)
    edge=np.exp(-((d+.075)/.0038)**2)
    shape=.48+.30*np.sin(x*1.9+.3)+.21*np.cos(x*3.1-1.6)
    grain=(np.sin(x*8591+y*15437)*np.cos(y*9823+x*7231))*.8
    layers=[]
    for base,a,b,c,e in [(11,31,104,75,38),(13,42,124,91,49),(17,55,147,118,69)]:
        layers.append(np.clip(base+light*31+band*a+ridge*shape*b+glint*c+edge*e+grain,0,255))
    return Image.fromarray(np.stack(layers,axis=-1).astype('uint8'),'RGB')
def fit_font(text, font_path, target=106, max_width=1050):
    while target>44:
        f=ImageFont.truetype(str(font_path),target)
        if max(f.getlength(l) for l in text.splitlines()) <= max_width: return f
        target-=2
    raise ValueError('title overflow')
def rounded(size,r):
    m=Image.new("L",size); ImageDraw.Draw(m).rounded_rectangle((0,0,size[0]-1,size[1]-1),radius=r,fill=255); return m
def frame_device(src, angle):
    sw=850; sh=round(src.height*sw/src.width)
    b=16; size=(sw+2*b,sh+2*b); device=Image.new('RGBA',size)
    d=ImageDraw.Draw(device)
    d.rounded_rectangle((0,0,size[0]-1,size[1]-1),radius=70,fill='#76818e')
    d.rounded_rectangle((4,4,size[0]-5,size[1]-5),radius=67,fill='#080a0d',outline='#252d35',width=3)
    screen=src.resize((sw,sh),Image.Resampling.LANCZOS)
    device.paste(screen,(b,b),rounded(screen.size,54))
    return device.rotate(angle,Image.Resampling.BICUBIC,expand=True)
def place_shadow(canvas, item, at, blur=39, strength=.67):
    x,y=at
    shadow=Image.new('RGBA',canvas.size); mask=Image.new('L',canvas.size)
    mask.paste(item.getchannel('A'),(x+6,y+22))
    mask=mask.filter(ImageFilter.GaussianBlur(blur)).point(lambda v:round(v*strength))
    shadow.putalpha(mask); canvas.alpha_composite(shadow); canvas.alpha_composite(item,at)
def float_widget(src,box):
    # Exact visible UI crop, not a fictional or redrawn control.
    widget=src.crop(box)
    nw=925; nh=round(widget.height*nw/widget.width)
    widget=widget.resize((nw,nh),Image.Resampling.LANCZOS)
    framed=Image.new('RGBA',(nw+12,nh+12)); d=ImageDraw.Draw(framed)
    d.rounded_rectangle((0,0,nw+11,nh+11),radius=41,fill='#8ea4bb')
    framed.paste(widget,(6,6),rounded(widget.size,35))
    return framed

def compose(i,src,logo,bold,regular):
    _,title,_,angle,crop=PANELS[i]
    canvas=background(i).convert('RGBA')
    d=ImageDraw.Draw(canvas)
    # Official V at modest scale, wordmark rather than splash artwork.
    brand=logo.copy().convert('RGBA'); brand.thumbnail((82,82),Image.Resampling.LANCZOS)
    logof=ImageFont.truetype(str(regular),36); brand_text='V E K A I D'
    total=brand.width+16+int(logof.getlength(brand_text))
    ox=(W-total)//2
    canvas.alpha_composite(brand,(ox,78))
    d.text((ox+brand.width+16,118),brand_text,font=logof,fill='#C5CCD5',anchor='lm')
    f=fit_font(title,bold)
    for j,line in enumerate(title.splitlines()):
        d.text((W//2,205+j*120),line,font=f,fill='#F3F5F7',anchor='mt',stroke_width=0)
    device=frame_device(src,angle)
    x=(W-device.width)//2; y=H-device.height-104
    assert y>=450 and x>=24 and x+device.width<=W-24
    place_shadow(canvas,device,(x,y))
    if crop:
        widget=float_widget(src,crop)
        # Re-emphasize the original daily-session card in place; keep the search,
        # learning navigation and dock visible.
        wx=(W-widget.width)//2-38; wy=y+int(device.height*.386)
        assert wx>=20 and wx+widget.width<=W-20 and wy+widget.height<H-400
        place_shadow(canvas,widget,(wx,wy),24,.65)
    return canvas.convert('RGB')
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--sources',type=Path,required=True)
    parser.add_argument('--index',type=Path,required=True)
    parser.add_argument('--logo',type=Path,required=True)
    parser.add_argument('--bold-font',type=Path,required=True)
    parser.add_argument('--regular-font',type=Path,required=True)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    idx=json.loads(args.index.read_text()); entries={s['path']:s for s in idx['images']}
    inputs=[]
    # Verify all sources before writing anything. This also fails closed on tampering.
    for name,*_ in PANELS:
        p=args.sources/name; meta=entries[name]
        if digest(p)!=meta['sha256']: raise ValueError('Capture hash mismatch: '+name)
        with Image.open(p) as im:
            if im.size!=(W,H) or im.mode!='RGB': raise ValueError('Capture dimensions/mode: '+name)
        inputs.append(p)
    args.output.mkdir(parents=True,exist_ok=True)
    logo=Image.open(args.logo)
    manifest={'locale':'fr-FR','source_commit':idx['source_commit'],'source_target':idx['target'],'source_index_sha256':digest(args.index),'logo_sha256':digest(args.logo),'panels':[]}
    for i,source in enumerate(inputs):
        name,title,slug,angle,crop=PANELS[i]; out=args.output/f'{i+1:02d}-{slug}.png'
        with Image.open(source) as src:
            compose(i,src,logo,args.bold_font,args.regular_font).save(out,optimize=True)
        with Image.open(out) as verify:
            verify.load(); assert verify.size==(W,H) and verify.mode=='RGB'
        manifest['panels'].append(dict(file=out.name,headline=title.replace('\n',' '),source=name,source_sha256=digest(source),output_sha256=digest(out),size=[W,H],mode='RGB',angle=angle,widget_crop=crop))
    (args.output/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
    print(f'PASS: {len(inputs)} authenticated inputs -> {len(inputs)} RGB {W}x{H} PNGs.')
if __name__=='__main__': main()
