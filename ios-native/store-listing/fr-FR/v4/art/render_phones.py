"""Original 3D smartphone model: extruded titanium frame, display, physical controls,
front sensor and neutral studio illumination. Real verified screenshot textures.
No third-party device mockup or re-drawn app interface."""
import bpy, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,radians
args=sys.argv[sys.argv.index('--')+1:]
root=Path(args[0]).resolve(); ids=[int(x) for x in args[1].split(',')] if len(args)>1 else list(range(7))
resolution=int(args[2]) if len(args)>2 else 100
W,H=1206,2622
# name, pitch, yaw, roll, scale, x, y, stage x, stage y, stage kind
SCENES=[
 ("01-Accueil.png",3,-12,-6,1.30,.035,-.66,0,0,'none'),
 ("02-Travail.png",-3,12,5,1.23,-.032,-.72,0,0,'none'),
 ("03-Academie.png",3,-5,-2,1.24,.014,-.70,0,0,'none'),
 ("08-Registre-preuves-Git.png",-5,10,5,1.04,-.03,.59,0,0,'none'),
 ("11-Veille-Sources.png",2,-12,-5,1.24,.03,-.74,0,0,'none'),
 ("23-Studio.png",-4,15,7,1.28,-.04,-.72,0,0,'none'),
 ("42-Compte-Invite.png",1,-5,-2,1.03,0,-.52,0,0,'none'),
]
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
idx=json.loads((root/'source/index.json').read_text());source={e['path']:e['sha256'] for e in idx['images']}
for name,*_ in SCENES:
 if sha(root/'source'/name)!=source[name]:raise ValueError('Capture hash mismatch: '+name)
def mat(name,color,rough=.3,metal=.0,coat=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes.get('Principled BSDF')
 n.inputs['Base Color'].default_value=(*color,1);n.inputs['Metallic'].default_value=metal;n.inputs['Roughness'].default_value=rough;n.inputs['Coat Weight'].default_value=coat
 return m
def profile(w,h,r,n=16):
 points=[]
 for cx,cy,a in [(w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)]:
  for j in range(n):
   th=radians(a+j*90/(n-1));points.append((cx+r*cos(th),cy+r*sin(th)))
 return points
def extruded(name,w,h,r,thick,bevel,material,bevelmat=None,parent=None,loc=(0,0,0)):
 rings=[(-thick/2,w-2*bevel,h-2*bevel,max(.001,r-bevel)),(-thick/2+bevel,w,h,r),(thick/2-bevel,w,h,r),(thick/2,w-2*bevel,h-2*bevel,max(.001,r-bevel))]
 verts=[];faces=[]
 for z,ww,hh,rr in rings:verts.extend((x,y,z) for x,y in profile(ww,hh,rr))
 n=len(verts)//4
 faces.append(tuple(reversed(range(n))))
 for k in range(3):
  for j in range(n):faces.append((k*n+j,k*n+(j+1)%n,(k+1)*n+(j+1)%n,(k+1)*n+j))
 faces.append(tuple(range(3*n,4*n)))
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
 ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);ob.data.materials.append(material)
 if bevelmat:ob.data.materials.append(bevelmat)
 for f in mesh.polygons:
  if f.index not in (0,len(mesh.polygons)-1):
   f.use_smooth=True
   if bevelmat and ((f.index-1)//n)!=1:f.material_index=1
 if parent:ob.parent=parent
 ob.location=loc
 return ob
def screen(name,path,w,h,r,z,parent):
 pts=profile(w,h,r,32);verts=[(x,y,z) for x,y in pts];mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],[tuple(range(len(verts)))]);mesh.update()
 uv=mesh.uv_layers.new(name='Native screenshot - exact aspect')
 for poly in mesh.polygons:
  for li in poly.loop_indices:
   x,y,_=verts[mesh.loops[li].vertex_index];uv.data[li].uv=(x/w+.5,y/h+.5)
 ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);ob.parent=parent
 m=bpy.data.materials.new('Unaltered VEKAID simulator screenshot');m.use_nodes=True;n=m.node_tree.nodes;n.clear()
 tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(path),check_existing=True);tex.interpolation='Linear';tex.extension='EXTEND'
 em=n.new('ShaderNodeEmission');em.inputs['Strength'].default_value=1
 out=n.new('ShaderNodeOutputMaterial');m.node_tree.links.new(tex.outputs['Color'],em.inputs['Color']);m.node_tree.links.new(em.outputs[0],out.inputs['Surface'])
 ob.data.materials.append(m);return ob
def button(name,parent,x,y,length,metal):
 # Side controls: physical raised polished oblong controls on the frame.
 o=extruded(name,.04,length,.014,.025,.006,metal,parent=parent,loc=(x,y,.0));o.rotation_euler[1]=radians(90)
 return o
def light(name,location,power,color,size,sy=None,target=(0,-.55,0)):
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.color=color
 if sy:d.shape='RECTANGLE';d.size=size;d.size_y=sy
 else:d.shape='DISK';d.size=size
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.location=location;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def make(i):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 scene=bpy.context.scene
 scene.render.engine='CYCLES';scene.cycles.samples=36;scene.cycles.use_denoising=False
 scene.cycles.max_bounces=4;scene.cycles.diffuse_bounces=2;scene.cycles.glossy_bounces=3
 scene.render.resolution_x=W;scene.render.resolution_y=H;scene.render.resolution_percentage=resolution
 scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
 scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=0;scene.view_settings.gamma=1
 scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.11,.11,.11,1);bg.inputs['Strength'].default_value=.32
 name,rx,ry,rz,scale,x,y,sx,sy,stagekind=SCENES[i]
 silver=mat('Matte black anodized aluminium',(.012,.012,.012),.39,.66)
 bevel=mat('Black machined edge',(.026,.026,.026),.34,.72)
 dark=mat('Black ceramic/glass',(.009,.009,.009),.18,.16,.3)
 graphite=mat('Graphite rear',(.022,.022,.022),.27,.55)
 buttonmat=mat('Polished controls',(.033,.033,.033),.2,.9)
 islandmat=mat('Optical sensor black',(.0008,.0008,.0008),.64,0,0)
 islandmat.node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value=.08
 lens=mat('Camera sensor glass',(.004,.006,.010),.31,.10,.08)
 group=bpy.data.objects.new('Original physical handset',None);bpy.context.collection.objects.link(group)
 group.rotation_euler=(radians(rx),radians(ry),radians(rz));group.scale=(scale,)*3
 # the curved enclosure has four depth rings; metal, front glass, and active display are distinct objects
 extruded('Black aluminium chassis',1.004,2.117,.125,.129,.012,silver,bevel,group)
 extruded('Rear ceramic',.975,2.09,.115,.014,.004,graphite,parent=group,loc=(0,0,-.065))
 extruded('Raised black screen glass',.981,2.096,.117,.017,.006,dark,parent=group,loc=(0,0,.066))
 screen('Actual app display',root/'source'/name,.947,.947*2622/1206,.104,.077,group)
 # Physical top sensor housing overlays only the blank central status-bar zone.
 extruded('Front sensor island',.235,.066,.033,.004,.001,islandmat,parent=group,loc=(0,.947,.0805))
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=.014)
 o=bpy.context.object;o.name='Front camera optical element';o.parent=group;o.location=(.079,.947,.083);o.scale=(1,1,.20);o.data.materials.append(lens)
 button('volume up',group,-.505,.515,.114,buttonmat);button('volume down',group,-.505,.36,.114,buttonmat)
 button('action control',group,-.505,.72,.066,buttonmat);button('power button',group,.505,.465,.17,buttonmat)
 # Slightly dark antenna seams, manufactured detail; no logos or borrowed CAD.
 for xx in (-.503,.503):
  for yy in (-.78,.79):
   ob=extruded('Antenna detail',.018,.014,.004,.053,.002,dark,parent=group,loc=(xx,yy,0));ob.rotation_euler[1]=radians(90)
 # Neutral studio lighting: preserve a genuinely black body with restrained edge highlights.
 group.location=(x,y,0)
 light('Large neutral key',(-2.2,2.0,3.8),440,(1,1,1),2.6,.64)
 light('Neutral edge light',(2.4,-.1,2.4),225,(1,1,1),3.7,.58)
 light('Neutral fill reflector',(.3,-3.0,2.2),180,(1,1,1),2.4,.75)
 light('Soft fill',(0,.8,4.5),80,(1,1,1),3.5)
 c=bpy.data.cameras.new('Studio portrait camera');o=bpy.data.objects.new('Studio portrait camera',c);bpy.context.collection.objects.link(o);o.location=(0,0,8);o.rotation_euler=(0,0,0);c.type='ORTHO';c.ortho_scale=3.68;scene.camera=o
 scene.render.filepath=str(root/'render'/f'{i+1:02d}-phone.png')
 bpy.ops.render.render(write_still=True)
 print('DONE_RENDER',i+1,flush=True)
for i in ids:make(i)
