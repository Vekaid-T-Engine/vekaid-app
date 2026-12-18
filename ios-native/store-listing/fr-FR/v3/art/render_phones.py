"""Original 3D smartphone model: extruded titanium frame, display, physical controls,
front sensor, studio illumination and plinth. Real verified screenshot textures.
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
 ("01-Accueil.png",8,-22,-9,1.22,.08,-.83,.18,-1.25,'disc'),
 ("02-Travail.png",-7,19,10,1.25,-.07,-.83,-.18,-1.24,'slab'),
 ("03-Academie.png",6,-15,-4,1.12,.025,-.77,.04,-1.26,'disc'),
 ("08-Registre-preuves-Git.png",-9,20,7,1.15,-.065,.60,-.04,.04,'slab'),
 ("11-Veille-Sources.png",11,-20,-9,1.17,.09,-.81,.18,-1.26,'disc'),
 ("23-Studio.png",-9,26,10,1.29,-.07,-.88,-.16,-1.26,'slab'),
 ("42-Compte-Invite.png",3,-12,-5,1.04,.04,-.64,.04,-1.20,'disc'),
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
 scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.13,.19,.28,1);bg.inputs['Strength'].default_value=.32
 name,rx,ry,rz,scale,x,y,sx,sy,stagekind=SCENES[i]
 silver=mat('Brushed aerospace titanium',(.31,.38,.46),.25,.84)
 bevel=mat('Polished edge',(.62,.69,.78),.18,.92)
 dark=mat('Black ceramic/glass',(.012,.017,.024),.18,.16,.3)
 graphite=mat('Graphite rear',(.045,.065,.09),.27,.55)
 buttonmat=mat('Polished controls',(.38,.47,.59),.2,.9)
 islandmat=mat('Optical sensor black',(.0015,.002,.0035),.22,.05,.22)
 lens=mat('Camera sensor sapphire',(.025,.055,.11),.19,.47,.4)
 group=bpy.data.objects.new('Original physical handset',None);bpy.context.collection.objects.link(group)
 group.rotation_euler=(radians(rx),radians(ry),radians(rz));group.scale=(scale,)*3
 # the curved enclosure has four depth rings; metal, front glass, and active display are distinct objects
 extruded('Titanium chassis',1.004,2.117,.125,.129,.012,silver,bevel,group)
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
 # Rounded contact plinth: device rests diagonally against the top surface (not a floating flat rectangle).
 stage=mat('Studio graphite plinth',(.055,.078,.115),.30,.62)
 stage_edge=mat('Titanium plinth bevel',(.18,.28,.40),.24,.78)
 if stagekind=='disc':
  bpy.ops.mesh.primitive_cylinder_add(vertices=96,radius=1.35,depth=.15,location=(sx,sy,-.58))
  ob=bpy.context.object;ob.name='Brushed titanium podium';ob.scale=(1,1.04,1);ob.data.materials.append(stage)
  bevelm=ob.modifiers.new('Precision rounded edge','BEVEL');bevelm.width=.085;bevelm.segments=5
  ob.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 else:
  ob=extruded('Machined presentation block',2.45,2.28,.22,.21,.08,stage,stage_edge,loc=(sx,sy,-.64));ob.rotation_euler[2]=radians(-11 if i%2 else 11)
 # Calculate lowest chassis point after rotation; align to plinth top to avoid floating body.
 bpy.context.view_layer.update()
 zmin=min((group.matrix_world @ Vector((xx,yy,zz))).z for xx in (-.50,.50) for yy in (-1.06,1.06) for zz in (-.076,.078))
 group.location=(x,y,-.503-zmin+.006 if stagekind=='disc' else -.535-zmin+.006)
 # Glossy reflections and soft emitter banks give the real frame a visible edge.
 light('Long key softbox',(-2.2,2.0,3.8),440,(.78,.88,1),2.6,.64)
 light('Cool rim',(2.4,-.1,2.4),320,(.53,.73,1),3.7,.58)
 light('Side silver reflector',(.3,-3.0,2.2),250,(.9,.95,1),2.4,.75)
 light('Soft fill',(0,.8,4.5),105,(1,1,1),3.5)
 c=bpy.data.cameras.new('Studio portrait camera');o=bpy.data.objects.new('Studio portrait camera',c);bpy.context.collection.objects.link(o);o.location=(0,0,8);o.rotation_euler=(0,0,0);c.type='ORTHO';c.ortho_scale=3.68;scene.camera=o
 scene.render.filepath=str(root/'render'/f'{i+1:02d}-phone.png')
 bpy.ops.render.render(write_still=True)
 print('DONE_RENDER',i+1,flush=True)
for i in ids:make(i)
