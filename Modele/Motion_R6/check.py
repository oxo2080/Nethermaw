import bpy as b, json, hashlib
from pathlib import Path
root=Path(__file__).parent
manifest=json.loads((root/'manifest.json').read_text())
results=[]
for rec in manifest:
 b.ops.wm.read_factory_settings(use_empty=True)
 sc=b.context.scene; sc.render.fps=24
 f=root/'GLB'/rec['file']
 assert hashlib.sha256(f.read_bytes()).hexdigest()==rec['sha256']
 b.ops.import_scene.gltf(filepath=str(f))
 objects=[o for o in sc.objects if o.type=='MESH']
 assert len(objects)==len(rec['pivots'])
 assert {'Leg_L','Leg_R','Head','Torso'}.issubset({o.name for o in objects})
 names={a.name for a in b.data.actions}
 assert all(any(name.startswith(c) for name in names) for c in rec['clips']),names
 for o in objects:
  if any(k in o.name for k in ('_Neck_','Canopy','Shard','Heartstone','_Mount','Diadem','Korona','Sash')):
   assert not o.animation_data or not o.animation_data.action,o.name
 results.append(dict(file=f.name,parts=len(objects),actions=sorted(names)))
print('OK',len(results))
(root/'BlenderCheck.json').write_text(json.dumps(results,indent=2))
parts=json.loads((root/'Parts.json').read_text())['parts']
for idx,rec in enumerate(parts):
 if idx%20==0: b.ops.wm.read_factory_settings(use_empty=True)
 f=root/rec['file']
 assert hashlib.sha256(f.read_bytes()).hexdigest()==rec['sha256']
 before=set(b.data.objects)
 b.ops.import_scene.gltf(filepath=str(f))
 mesh,=[obj for obj in set(b.data.objects)-before if obj.type=='MESH']
 assert len(mesh.children)==1 and mesh.children[0].location.length<1e-6
 assert len(mesh.data.polygons)>0
 assert all(abs(a-c)<1e-5 for a,c in zip(mesh.dimensions,[rec['size'][i] for i in [0,2,1]]))
print('Parts OK',len(parts))
