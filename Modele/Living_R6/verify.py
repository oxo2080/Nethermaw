import bpy as b,json,math,hashlib
from pathlib import Path
from mathutils import Vector
from itertools import groupby
root=Path(__file__).parent
rows=json.loads((root/'manifest.json').read_text())
results=[]
(root/'Sheets').mkdir(exist_ok=True)
for idx,(line,items) in enumerate(groupby(rows,key=lambda x:x['line'])):
 b.ops.wm.read_factory_settings(use_empty=True)
 sc=b.context.scene;sc.render.fps=24
 sc.world=b.data.worlds.new('Studio');sc.world.color=(.042,.035,.063)
 sc.render.engine='CYCLES';sc.cycles.samples=4;sc.cycles.use_denoising=True;sc.cycles.max_bounces=2
 sc.render.resolution_x=2400;sc.render.resolution_y=400;sc.render.resolution_percentage=100
 sc.view_settings.view_transform='Standard'
 for j,m in enumerate(items):
  f=root/'GLB'/m['file'];assert hashlib.sha256(f.read_bytes()).hexdigest()==m['sha256']
  before=set(sc.objects)
  b.ops.import_scene.gltf(filepath=str(f))
  objs=list(set(sc.objects)-before)
  assert len([o for o in objs if o.type=='MESH'])==len(m['pivots'])
  def snapshot(frame):
   sc.frame_set(frame)
   return {o.name:[x for row in o.matrix_world for x in row] for o in objs if o.type=='MESH'}
  start=snapshot(0);end=snapshot(144)
  assert all(abs(v-end[k][i])<.0002 for k,vals in start.items() for i,v in enumerate(vals))
  moving=set()
  for frame in [9,21,34,64]:
   now=snapshot(frame)
   moving.update(k for k in start if any(abs(x-y)>.0001 for x,y in zip(now[k],start[k])))
  assert len(moving)>=4,(f,moving)
  results.append(dict(file=f.name,moving=len(moving)))
  for o in objs:
   if not o.parent:o.location.x+=(j-2.5)*2.65;o.rotation_euler.z+=.25
 sc.frame_set(9)
 for rot,pow,col in [((.54,-.58,-.32),2.6,(1,.85,.7)),((-.85,.62,.7),2.3,(.45,.82,1)),((1.26,.49,.32),1.35,(.8,.85,1))]:
  b.ops.object.light_add(type='SUN',rotation=rot);sun=b.context.object;sun.data.color=col;sun.data.energy=pow;sun.data.angle=.3
 b.ops.object.camera_add(location=(0,-24,3.8));cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=15.9
 cam.rotation_euler=(Vector((0,0,.93))-cam.location).to_track_quat('-Z','Y').to_euler()
 sc.render.filepath=str(root/'Sheets'/(line+'.png'));b.ops.render.render(write_still=True)
 print('CHECKED',line,len(results),flush=True)
assert len(results)==94
(root/'Check.json').write_text(json.dumps(results,indent=2))