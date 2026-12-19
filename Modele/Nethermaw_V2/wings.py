import bpy as b,bmesh,math
from pathlib import Path
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
root=Path('Modele/Nethermaw_V2').resolve()
dest=root/'Motion';dest.mkdir(exist_ok=True)
sc=b.context.scene;sc.render.fps=24;sc.frame_start=1;sc.frame_end=49
for f in sorted((root/'Traits').glob('*/*BodyBack*.glb')):
 b.ops.import_scene.gltf(filepath=str(f))
 obj=b.context.selected_objects[0]
 m=obj.data
 # Grupy po wspólnej pozycji, bez rozcinania ciągłych ścian.
 keys=[tuple(round(v,5) for v in x.co) for x in m.vertices]
 links={v:set() for v in keys}
 for edge in m.edges:
  a,c=[keys[i] for i in edge.vertices];links[a].add(c);links[c].add(a)
 ids={}
 for key in keys:
  if key in ids:continue
  group={key};stack=[key]
  while stack:
   v=stack.pop()
   for k in links[v]-group:group.add(k);stack.append(k)
  lo=min(v[0] for v in group);hi=max(v[0] for v in group)
  sign=0 if lo<-.018 and hi>.018 else (1 if hi+lo>0 else -1)
  for v in group:ids[v]=sign
 parts=[];count=0
 for side,name in [(-1,'Left'),(0,'Root'),(1,'Right')]:
  bm=bmesh.new();bm.from_mesh(m);bm.verts.ensure_lookup_table()
  bmesh.ops.delete(bm,geom=[v for v in bm.verts if ids[keys[v.index]]!=side],context='VERTS')
  if not bm.faces:bm.free();continue
  count+=len(bm.faces)
  sub=m.copy()
  pivot=Vector((side*.065,-.048,.126)) if side else Vector()
  # Umieszczenie zawiasu na wewnętrznej krawędzi skrzydła.
  if side:
   nearest=min(bm.verts,key=lambda v:(v.co-pivot).length)
   pivot=nearest.co.copy()
  for v in bm.verts:v.co-=pivot
  bm.to_mesh(sub);bm.free()
  part=b.data.objects.new(f.stem+'_'+name,sub);sc.collection.objects.link(part);part.location=pivot
  if side:
   for frame,angle in [(1,0),(12,32),(23,32),(31,-5),(37,3),(44,0),(49,0)]:
    part.rotation_euler.z=-side*math.radians(angle)
    part.keyframe_insert(data_path='rotation_euler',frame=frame)
  print(name,len(sub.polygons),tuple(round(i,3) for i in pivot))
  parts.append(part)
 assert count==len(m.polygons) and len(parts)>=2
 b.data.objects.remove(obj,do_unlink=True)
 b.ops.object.select_all(action='DESELECT')
 for p in parts:p.select_set(True)
 sc.frame_set(1)
 b.ops.export_scene.gltf(filepath=str(dest/(f.stem+'.glb')),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='SCENE')
 for p in parts:b.data.objects.remove(p,do_unlink=True)

# Jeden klip dla obu połówek po eksporcie przez Blendera.
import struct,json
def merge(file):
 raw=file.read_bytes();e=20+struct.unpack_from('<I',raw,12)[0];j=json.loads(raw[20:e])
 clip={'name':'Fold_Open','channels':[],'samplers':[]}
 for anim in j['animations']:
  offset=len(clip['samplers'])
  for ch in anim['channels']:ch['sampler']+=offset
  clip['channels']+=anim['channels'];clip['samplers']+=anim['samplers']
 assert len({c['target']['node'] for c in clip['channels']})==2
 j['animations']=[clip]
 h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
 file.write_bytes(struct.pack('<4sIII4s',b'glTF',2,20+len(h)+len(raw)-e,len(h),b'JSON')+h+raw[e:])
for file in dest.glob('*BodyBack*.glb'):merge(file)
