import bpy as b, json, math
from pathlib import Path
from mathutils import Vector
root=Path(__file__).parent
meta=json.loads((root/'Fit.json').read_text())
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.use_denoising=True;sc.cycles.max_bounces=2
sc.world=b.data.worlds.new('Studio');sc.world.color=(.20,.22,.28)
sc.view_settings.view_transform='Standard'
sc.render.resolution_x=1440;sc.render.resolution_y=1560;sc.render.resolution_percentage=100
def mat(name,c):
 m=b.data.materials.new(name);m.use_nodes=True;m.node_tree.nodes.get('Principled BSDF').inputs[0].default_value=(*c,1);return m
skin=mat('Skin',(.52,.28,.16));ink=mat('Ink',(.014,.012,.02));iris=mat('Iris',(.19,.62,.56))
def head(x,z):
 v=[];f=[]
 for j in range(14):
  a=(j-6 if j<7 else j-7)*math.pi/12
  r=.3+.3*math.cos(a)
  for i in range(32):
   t=2*math.pi*i/32
   v.append((x+r*math.cos(t),r*math.sin(t),z+(-.3 if j<7 else .3)+.3*math.sin(a)))
   if j:
    k=(j-1)*32+i;m=(j-1)*32+(i+1)%32
    f.append((k,m,m+32,k+32))
 f.extend([tuple(range(31,-1,-1)),tuple(range(416,448))])
 me=b.data.meshes.new('R6');me.from_pydata(v,[],f);me.materials.append(skin)
 sc.collection.objects.link(b.data.objects.new('Head',me))
 for s in [-1,1]:
  for w,h,m,y in [(.22,.122,ink,.56),(.078,.092,iris,.581)]:
   b.ops.mesh.primitive_cube_add(size=1,location=(x+s*.22,y,z-.033));o=b.context.object;o.dimensions=(w,.043,h);o.rotation_euler.z=-s*.37;o.data.materials.append(m)
 b.ops.mesh.primitive_cube_add(size=1,location=(x,.597,z-.285));o=b.context.object;o.dimensions=(.15,.034,.027);o.data.materials.append(ink)
for key,d in meta.items():
 row=key[:2]
 for fixed in [False,True]:
  path=root/'GLB'/(key+'.glb') if fixed else root.parent/d['source']
  b.ops.import_scene.gltf(filepath=str(path))
  o=next(o for o in b.context.selected_objects if o.type=='MESH')
  assert len(o.data.uv_layers)>0 and o.data.materials
  assert max(abs(v/.28-u) for v,u in zip(o.dimensions,[d['size'][0],d['size'][2],d['size'][1]]))<.001 if fixed else True
  if row not in ['02','06','09']:b.data.objects.remove(o,do_unlink=True);continue
  x=-2.24 if fixed else 2.24;z=[3.38,0,-3.38][['02','06','09'].index(row)]
  o.location=(x,0,z+.6);o.scale=(1/.28,)*3
  head(x,z)
for r,power in [((-1,.38,-.46),2.4),((1,-.38,.22),1.25)]:
 b.ops.object.light_add(type='SUN',rotation=r);o=b.context.object;o.data.energy=power;o.data.angle=.3
b.ops.object.camera_add(location=(0,30,.7));sc.camera=b.context.object
sc.camera.rotation_euler=(Vector((0,0,.7))-sc.camera.location).to_track_quat('-Z','Y').to_euler()
sc.camera.data.type='ORTHO';sc.camera.data.ortho_scale=9.95
sc.render.filepath=str(root/'Before_After.png');b.ops.render.render(write_still=True)