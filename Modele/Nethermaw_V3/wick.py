import bpy as b, math, random
from mathutils import Vector
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;root=Path("Forest").resolve();root.mkdir(exist_ok=True)
random.seed(347)
def rgb(h):return [((int(h[i:i+2],16)/255)**2.2) for i in [0,2,4]]
colors=list(map(rgb,['1d182b','3f2941','78392e','b85936','e8cb93','30cbb2','a5ffe9','342435']))
tex=b.data.images.new('Wickjaw',64,64,alpha=True)
pixels=[]
for y in range(64):
 for x in range(64):
  k=random.choice([.79,.93,.97,1,1,1.08,1.25])*(1.15 if y%16==14 else 1)
  pixels.extend([min(1,v*k) for v in colors[(y//16)*2+x//32]]+[1])
tex.pixels[:]=pixels;tex.filepath_raw=str(root/'Wickjaw.png');tex.file_format='PNG';tex.save();tex.pack()
m=b.data.materials.new('Bark');m.use_nodes=True;nt=m.node_tree;t=nt.nodes.new('ShaderNodeTexImage');t.image=tex;t.interpolation='Closest';bs=nt.nodes.get('Principled BSDF');nt.links.new(t.outputs[0],bs.inputs[0]);bs.inputs['Roughness'].default_value=.55
def setmat(o,i,n):
 o.name=n;o.data.materials.append(m)
 uv=o.data.uv_layers.active
 if not uv:uv=o.data.uv_layers.new()
 for loop in o.data.loops:
  v=o.data.vertices[loop.vertex_index].co
  uv.data[loop.index].uv=((i%2*32+16+v.x*10+v.y*4)/64,(i//2*16+8+v.z*4+v.y*2)/64)
 return o
def egg(n,p,s,i,seg=10,r=6):
 b.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=r,location=p)
 o=b.context.object;o.scale=s;return setmat(o,i,n)
def rod(n,p,q,a,c,i,s=6):
 p,q=Vector(p),Vector(q);v=q-p
 b.ops.mesh.primitive_cone_add(vertices=s,radius1=a,radius2=c,depth=v.length,location=(p+q)*.5)
 o=b.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
 return setmat(o,i,n)
def fungus(p,s,n):
 x,y,z=p
 for j in [-1,0,1]:
  a=(x+j*.12*s,y,z);q=(x+j*.17*s,y+.04*s,z+(.32-.04*j)*s);u=(x+j*.29*s,y,z+(.9-.21*abs(j))*s)
  rod(n,a,q,.105*s,.083*s,0);rod(n,q,u,.085*s,.047*s,5)
  rod(n,u,(u[0]+j*.03*s,y,u[2]+s*.105),.065*s,.032*s,6)
  if not j:rod(n,q,(x+.13*s,y-.09*s,z+.62*s),.052*s,.015*s,4)
egg('Body',(0,.29,.72),(.84,1.18,.52),0)
egg('Thorax',(0,-.55,.89),(.86,.61,.52),1)
egg('Mask',(0,-1.03,.82),(.61,.55,.41),0)
for k in [-1,1]:
 a=egg('WingCase',(k*.394,.49,1.01),(.49,1.11,.48),2);a.rotation_euler.x=-.14
 for j in range(3):
  x=k*(.43+.05*j);y=.26+.34*j
  rod('Mark',(x,y,1.52-.065*j),(x+k*.28,y+.13,1.395-.072*j),.049,.016,3,4)
 rod('Brow',(k*.09,-1.5,1.04),(k*.71,-1.07,1.23),.11,.03,4)
 egg('Eye',(k*.39,-1.408,.9),(.107,.086,.093),6,7,4)
 P=[(k*.34,-1.28,.72),(k*.78,-1.64,.77),(k*.85,-2.05,.94),(k*.57,-2.45,1.21),(k*.21,-2.67,1.48)]
 for i in range(4):rod('Jaw',P[i],P[i+1],[.21,.19,.15,.083][i],[.2,.16,.09,.005][i],1 if i<2 else 4)
 for j in [1,2]:rod('Tooth',P[j],(k*.37,P[j][1]-.22,P[j][2]+.12),.12,.006,4,5)
 for j in range(3):
  y=-.69+.66*j;v=(j-1)*.52
  a=(k*.58,y,.65);c=(k*1.04,y+v*.54,.89);d=(k*1.29,y+v,.13);e=(k*1.52,y+v-.14,.008)
  rod('Leg',a,c,.155,.13,1,5);rod('Shin',c,d,.142,.054,0,5);rod('Foot',d,e,.08,.008,4,5)
  rod('Knee',c,(c[0]+k*.12,c[1],1.02),.115,.01,3,5)
fungus((0,.42,1.36),.88,'Wick')
def export(name,objects):
 # Grupowanie sztywnych elementów do osobnych części.
 groups={}
 for o in objects:
  key=o.name.split('.')[0]
  if name!='Wickjaw':key=name
  elif key in ('Leg','Shin','Foot','Knee'):key='Leg'+str((int(o.name.split('.')[-1]) if '.' in o.name else 0))
  elif key in ('Jaw','Tooth'):key='JawL' if o.location.x<0 else 'JawR'
  elif key in ('WingCase','Mark'):key='CaseL' if o.location.x<0 else 'CaseR'
  elif key not in ('Wick','Eye'):key='Body'
  groups.setdefault(key,[]).append(o)
 objects=[]
 for key,parts in groups.items():
  b.ops.object.select_all(action='DESELECT')
  for o in parts:o.select_set(True)
  b.context.view_layer.objects.active=parts[0]
  if len(parts)>1:b.ops.object.join()
  parts[0].name='NM_'+key;objects.append(parts[0])
 b.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True);o.location*=.28;o.scale*=.28
 b.ops.export_scene.gltf(filepath=str(root/(name+'.glb')),use_selection=True,export_format='GLB',export_apply=True)
 for o in objects:o.location/=.28;o.scale/=.28
 return objects
export('Wickjaw',list(sc.objects))
old=set(sc.objects);fungus((0,0,0),1,'Wickmoss');cluster=set(sc.objects)-old;cluster=export('Wickmoss',cluster)
for o in cluster:o.location+=Vector((-2.35,.04,0))
old=set(sc.objects)
for j in range(3):
 for i,sz in enumerate([1,.9,.78,.62]):
  a=egg('Shelf',((j%2)*.33,.12*j,.34*j+.1+i*.047),(.72*sz,.51*sz,.09),[5,4,2,1][i],8,4)
cluster=set(sc.objects)-old;cluster=export('EchoShelf',cluster)
for o in cluster:o.location+=Vector((-2.75,1,0))
b.ops.mesh.primitive_plane_add(size=70);floor=b.context.object;stone=b.data.materials.new('Ground');stone.use_nodes=True;stone.node_tree.nodes.get('Principled BSDF').inputs[0].default_value=(.018,.013,.028,1);floor.data.materials.append(stone)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((-3,-4,6),650,(1,.7,.45)),((4,1,3),430,(.24,.79,1)),((-2,4,4),570,(.21,1,.75))]:
 b.ops.object.light_add(type='AREA',location=xyz);o=b.context.object;o.data.energy=power;o.data.size=4;o.data.color=c;aim(o,(0,0,.7))
sc.world=b.data.worlds.new('Dusk');sc.world.color=(.09,.075,.15)
b.ops.object.camera_add(location=(4,-9,6.2));cam=b.context.object;aim(cam,(-.63,-.52,.81));cam.data.type='ORTHO';cam.data.ortho_scale=6.9;sc.camera=cam
sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.use_denoising=True;sc.render.resolution_x=1200;sc.render.resolution_y=820;sc.render.resolution_percentage=100
sc.render.filepath=str(root/'Forest.png');b.ops.render.render(write_still=True)
