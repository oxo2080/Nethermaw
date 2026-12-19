import bpy as b, json, math, struct, hashlib
from pathlib import Path
from mathutils import Vector as V
from collections import Counter

root=Path(__file__).resolve().parent
v3=root.parent/'Mapa_V3'
assert (root/'Route.json').read_bytes()==(v3/'Route.json').read_bytes()
route=json.loads((root/'Route.json').read_text())
path=[V((x,-z,y)) for x,y,z in route['xyzStuds']]
def cameras(folder):
 b.ops.wm.open_mainfile(filepath=str(folder/'Brink.blend'),load_ui=False,use_scripts=False)
 sc=b.context.scene
 return {name:[list(sc.objects[name].location),list(sc.objects[name].rotation_euler),sc.objects[name].data.lens,sc.objects[name].data.sensor_width,sc.render.resolution_x,sc.render.resolution_y,sc.render.resolution_percentage] for name in ['Panorama','Descent']}
cams=cameras(v3)
assert cams==cameras(root)
assert all(i.packed_file for i in b.data.images if i.source=='FILE' and i.name.endswith('.jpg'))
mesh=b.data.objects['Hillside'].data
edges=Counter(tuple(sorted(e)) for f in mesh.polygons for e in f.edge_keys)
for (i,j),n in edges.items():
 if n==2:continue
 a,d=mesh.vertices[i].co,mesh.vertices[j].co
 assert n==1 and ((a.x==d.x and a.x in [-150,150]) or (a.y==d.y and a.y in [-211,71.5]))
raw=(root/'Brink.glb').read_bytes()
assert raw[:4]==b'glTF' and len(raw)==struct.unpack_from('<I',raw,8)[0]
g=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert len(g['images'])==5 and all('bufferView' in i for i in g['images'])
tris=uv=0
for m in g['meshes']:
 for p in m['primitives']:
  a=p['attributes'];tris+=g['accessors'][p['indices']]['count']//3
  if 'baseColorTexture' in g['materials'][p['material']]['pbrMetallicRoughness']:
   assert g['accessors'][a['TEXCOORD_0']]['count']==g['accessors'][a['POSITION']]['count']
   uv+=1
assert uv
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=str(root/'Brink.glb'))
sc=b.context.scene;dg=b.context.evaluated_depsgraph_get()
count=0;worst=0
for a,d in zip(path,path[1:]):
 r=(d-a).cross(V((0,0,1))).normalized();steps=max(1,math.ceil((d-a).length*2))
 for j in range(steps+1):
  for i in [-2,0,2]:
   p=a.lerp(d,j/steps)+r*i
   hit,pt,_,_,o,_=sc.ray_cast(dg,(p+V((0,0,6)))*.28,(0,0,-1),distance=7*.28)
   assert hit and abs(pt.z/.28-p.z)<=.45,(p,pt,o)
   count+=1;worst=max(worst,abs(pt.z/.28-p.z))
assert count==route['samples']==5355 and not route['issues']
report=dict(triangles=tris,images=[i['name'] for i in g['images']],texturedPrimitivesUV=uv,points=len(path),distanceMeters=sum((d-a).length for a,d in zip(path,path[1:]))*.28,dropMeters=(path[0].z-path[-1].z)*.28,checks=count,maxDeviationStuds=worst,cameras=cams,interiorOpenEdges=0,routeSHA256=hashlib.sha256((root/'Route.json').read_bytes()).hexdigest())
print(report)
(root/'Check.json').write_text(json.dumps(report,indent=2))
