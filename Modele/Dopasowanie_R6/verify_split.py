import bpy,json,sys
from pathlib import Path
from mathutils import Quaternion,Vector
from mathutils.bvhtree import BVHTree
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from split import report,read,dest,tracks,np
checks={};preview={}
def mesh(r):
 path=dest/r['file']
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(path))
 obj,=[o for o in bpy.context.scene.objects if o.type=='MESH']
 assert obj.data.uv_layers and obj.data.materials and len(obj.data.polygons)==r['triangles']
 assert any(n.type=='TEX_IMAGE' and n.image and n.image.size[0]>0 for n in obj.data.materials[0].node_tree.nodes)
 _,(v,_,uv,i),_=read(path)
 img=next(n.image for n in obj.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE')
 w,h=img.size
 tex=np.array(img.pixels[:]).reshape(h,w,4)
 rgb=tex[((1-uv[:,1])*h).astype(int).clip(0,h-1),(uv[:,0]*w).astype(int).clip(0,w-1),:3]
 preview[r['name']]=dict(p=r['pivot'],a=np.column_stack(((v.astype(float)/.28-r['pivot']).round(5),np.round(rgb*255))).flatten().tolist(),f=i.flatten().tolist())
 return [Vector(x/.28) for x in v],i.reshape(-1,3).tolist()
for key,rec in report.items():
 vs,fs=mesh(rec['Mount'])
 static=BVHTree.FromPolygons(vs,fs,all_triangles=True)
 for side in ['L','R']:
  r=rec[side];v,f=mesh(r);p=Vector(r['pivot'])
  # Badamy styk w okolicy gniazda, pomijając odległe ozdoby.
  near=[tri for tri in f if min((v[i]-p).length for i in tri)<.2]
  result=checks[r['name']]={}
  for clip,id in r['rotations'].items():
   hits=[]
   for x,y,z,w in tracks[id] if id!=None else [(0,0,0,1)]:
    rot=Quaternion((w,x,y,z)).normalized()
    moving=BVHTree.FromPolygons([p+rot@(a-p) for a in v],near,all_triangles=True)
    hits.append(len(static.overlap(moving)))
   result[clip]=dict(samples=len(hits),minPairs=min(hits))
   assert min(hits)>0,(key,side,clip,min(hits))
(root/'SplitCheck.json').write_text(json.dumps(checks,indent=2))
print('TEST OK',sum(c['samples'] for d in checks.values() for c in d.values()))
(root/'Detail.json').write_text(json.dumps(preview,separators=(',',':')))