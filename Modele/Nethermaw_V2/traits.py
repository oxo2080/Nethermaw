from pathlib import Path
import numpy as np,json,struct
out=Path('Modele/Nethermaw_V2/Traits')
meta={}
for f in sorted(Path('Modele/Relikty_Popiolu_II/GLB').glob('*/*.glb')):
 n=int(f.name[:2]);slot=f.name.split('_')[1]
 if slot=='Hat' and 'Wasy' not in f.name:
  f=Path('Modele/Przymiarki_R6/GLB')/f.parent.name/f.name
 elif not (slot=='BodyBack' and n in [3,5,6] or slot=='WaistBack' and n in [1,3,5]):continue
 b=bytearray(f.read_bytes());e=20+struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:e])
 p=j['meshes'][0]['primitives'][0];assert len(j['meshes'][0]['primitives'])==1
 def acc(k):
  a=j['accessors'][p['attributes'][k]];v=j['bufferViews'][a['bufferView']]
  return a,np.ndarray((a['count'],3),'<f4',b,e+8+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',12),4))
 a,vs=acc('POSITION');_,ns=acc('NORMAL')
 v=vs.astype(float)/.28
 def fn(q):
  if slot!='Hat':return q*.85
  w=q.copy()
  # Zachowanie podstaw pod gęstsze fryzury
  w[:,1]-=.15*np.maximum(0,q[:,1]-.5)
  return w
 vs[:]=fn(v)*.28
 jac=np.stack([(fn(v+d)-fn(v-d))/.0002 for d in np.eye(3)*.0001],axis=1)
 assert np.min(np.linalg.det(jac))>0
 N=np.linalg.solve(jac,ns[:,:,None])[:,:,0]
 ns[:]=N/np.linalg.norm(N,axis=1)[:,None]
 assert np.isfinite(ns).all()
 a['min']=vs.min(0).tolist();a['max']=vs.max(0).tolist()
 h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
 dst=out/f.parent.name/f.name;dst.parent.mkdir(parents=True,exist_ok=True)
 dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,20+len(h)+len(b)-e,len(h),b'JSON')+h+b[e:])

 meta[f.stem]=dict(attachment=j['nodes'][0]['extras']['Attachment'],center=((vs.max(0)+vs.min(0))/.56).round(5).tolist(),size=((vs.max(0)-vs.min(0))/.28).round(5).tolist())
(out/'Traits.json').write_text(json.dumps(meta,indent=2))
print(len(meta))