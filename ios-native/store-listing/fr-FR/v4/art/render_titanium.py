"""Original 3D titanium ribbons, rendered offline with Blender 4.3.2."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
out=Path(args[0] if args else '/tmp/vekaid-titanium.png').resolve()
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.render.engine='CYCLES'; scene.cycles.samples=32
scene.cycles.use_denoising=False
scene.render.resolution_x=4221; scene.render.resolution_y=1311; scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'; scene.render.image_settings.color_mode='RGBA'
scene.render.filepath=str(out)
scene.view_settings.view_transform='AgX'; scene.view_settings.look='AgX - Medium High Contrast'
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.09,.12,.19,1)
scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.34

def mat(name,color,rough,metal):
 m=bpy.data.materials.new(name);m.use_nodes=True; n=m.node_tree.nodes.get('Principled BSDF')
 n.inputs['Base Color'].default_value=(*color,1);n.inputs['Metallic'].default_value=metal;n.inputs['Roughness'].default_value=rough
 return m
silver=mat('Liquid titanium',(.39,.48,.58),.25,.84)
dark=mat('Graphite titanium',(.085,.14,.22),.32,.82)
edge=mat('Silver edge',(.58,.68,.78),.2,.9)
def ribbon(name,phase,width,offset,zbase,material,cycles=1.6):
 # soft rounded 3D folds: one continuous strip, rotated around its tangent.
 verts=[]; faces=[]; n=650; k=16
 for j in range(n):
  t=j/(n-1); x=-20+40*t
  y=offset+1.6*math.sin(2*math.pi*(cycles*t)+phase)+.44*math.sin(2*math.pi*3.1*t+.6)
  z=zbase+.7*math.sin(2*math.pi*1.7*t+.9+phase)
  a=.78*math.sin(2*math.pi*2.7*t+phase)+.37
  w=width*(.72+.28*math.cos(2*math.pi*1.3*t+phase))
  for m in range(k):
   theta=2*math.pi*m/k; yy=w*math.cos(theta); zz=.125*math.sin(theta)
   verts.append((x,y+yy*math.cos(a)-zz*math.sin(a),z+yy*math.sin(a)+zz*math.cos(a)))
  if j:
   for m in range(k):
    u=(j-1)*k+m;v=(j-1)*k+(m+1)%k
    faces.append((u,v,v+k,u+k))
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
 ob=bpy.data.objects.new(name,mesh);scene.collection.objects.link(ob);ob.data.materials.append(material)
 for p in mesh.polygons:p.use_smooth=True
 return ob
ribbon('Liquid Silver main',-.35,1.04,-.6,1.5,silver)
ribbon('Titanium Blue fold',.5,.75,-1.15,.85,dark)
ribbon('Fine silver filament',-.15,.075,.22,2.4,edge,cycles=1.6)
# Long, broad highlights crossing panorama. Lights face down.
def light(name,location,power,color,size,size_y):
 data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='RECTANGLE';data.size=size;data.size_y=size_y
 ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob);ob.location=location;ob.rotation_euler=(Vector((location[0],0,0))-ob.location).to_track_quat('-Z','Y').to_euler()
for x in (-13,-6.5,0,6.5,13):
 light('softbox A',(x,5,7),1100,(.72,.83,1),7,3)
 light('softbox B',(x,-5,5.5),780,(.62,.76,1),7,1.2)
light('long highlight',(0,1.8,9),2300,(1,1,1),31,1.7)
cam=bpy.data.cameras.new('Ortho'); ob=bpy.data.objects.new('Ortho',cam);scene.collection.objects.link(ob);ob.location=(0,0,24);ob.rotation_euler=(0,0,0);cam.type='ORTHO';cam.ortho_scale=35.0;scene.camera=ob
bpy.ops.render.render(write_still=True)
