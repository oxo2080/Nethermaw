from pathlib import Path
import struct,json,numpy as np,hashlib
root=Path(__file__).resolve().parent
def read(f):
 b=f.read_bytes();e=20+struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:e])
 def data(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
  return np.frombuffer(b,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],count=a['count']*{'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']],offset=e+8+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
 return g,[data(i) for i in range(4)],b[e+8:]
def groups(q,faces):
 _,ids=np.unique(q.round(4),axis=0,return_inverse=True)
 ids=ids.flatten()
 parent=list(range(len(q)))
 def find(i):
  while parent[i]!=i:i=parent[i]
  return i
 for a,b,c in ids[faces]:parent[find(a)]=find(b);parent[find(c)]=find(b)
 by={}
 for i,a in enumerate(ids[faces[:,0]]):by.setdefault(find(a),[]).append(i)
 return list(by.values())
import copy,re
dest=root/'Split';dest.mkdir(exist_ok=True)
motion=root.parent/'Motion_R6'
manifest=json.loads((motion/'manifest.json').read_text())
tracks=json.loads((motion/'Tracks.json').read_text())['tracks']
def digest(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def image(g,b):
 v=g['bufferViews'][4];i=v['byteOffset'];return b[i:i+v['byteLength']]
def save(g,blob,arrays,name):
 h=copy.deepcopy(g);data=bytearray()
 h['nodes'][0]['name']=h['meshes'][0]['name']=name
 for i,a in enumerate([*arrays,image(g,blob)]):
  v=h['bufferViews'][i];data.extend(bytes(-len(data)%4));v['byteOffset']=len(data)
  if i<4:
   acc=h['accessors'][i];acc['count']=len(a)
   for k,fn in [('min',np.min),('max',np.max)]:
    if k in acc:acc[k]=fn(a,axis=0).reshape(-1).tolist()
   a=a.tobytes()
  v['byteLength']=len(a);data.extend(a)
 h['buffers'][0]['byteLength']=len(data);data.extend(bytes(-len(data)%4))
 j=json.dumps(h,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
 f=dest/(name+'.glb')
 f.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(data),len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
 gh,out,bb=read(f)
 assert image(gh,bb)==image(g,blob)
 for a,b in zip(arrays,out):assert np.array_equal(a.flatten(),b.flatten())
 return f
report={}
for f in sorted((root/'GLB').glob('*zul*.glb')):
 g,(pos,nor,uv,idx),blob=read(f)
 q=pos.astype(float)/.28;faces=idx.reshape(-1,3)
 parts={'L':[],'R':[],'Mount':[]};pivots={'Mount':np.zeros(3)}
 moth=f.name.startswith('06')
 for ii in groups(q,faces):
  vs=q[faces[ii].flatten()];lo=vs.min(0);hi=vs.max(0)
  side='Mount'
  # Sztywny grzebień (22 trójkąty) i gniazda (32) zostają na głowie.
  shaft=len(ii)==(70 if moth else 118)
  detail=(len(ii) in (14,24) and lo[1]>.25) if moth else len(ii) in (26,100)
  if (lo[0]>.05 or hi[0]<-.05) and (shaft or detail):
   side='L' if hi[0]<0 else 'R'
   if shaft:
    base=vs[vs[:,1]<lo[1]+.085]
    pivots[side]=(base.min(0)+base.max(0))/2
  parts[side].extend(ii)
 assert len(parts['L'])==len(parts['R']) and sorted(sum(parts.values(),[]))==list(range(len(faces)))
 rec=report[f.stem]={}
 for side,ii in parts.items():
  name=f.stem+'_'+side;ids,ix=np.unique(faces[ii].flatten(),return_inverse=True)
  a=[pos[ids],nor[ids],uv[ids],ix.astype(idx.dtype)]
  out=save(g,blob,a,name)
  assert np.array_equal(pos[faces[ii]],a[0][a[3].reshape(-1,3)])
  v=q[ids];center=(v.min(0)+v.max(0))/2;p=pivots[side]
  rec[side]=dict(file=out.name,sha256=digest(out),name=name,triangles=len(ii),center=center.tolist(),pivot=p.tolist(),pivotFromCenter=(p-center).tolist(),size=np.ptp(v,axis=0).tolist())
  if side!='Mount':
   sample=next(r for r in manifest if name in r['clips']['Idle']['map'])
   rec[side]['rotations']={k:c['map'].get(name,{}).get('rotation') for k,c in sample['clips'].items()}
  print(name,len(ii),p.round(3))
(root/'Split.json').write_text(json.dumps(report,indent=2))
cfg=root.parents[1]/'src/shared/Config'
fit=json.loads((root/'Fit.json').read_text())
plan={}
for path in ('RacePiecesFit','HatFitV4'):
 names=re.findall(r'\["([^"]+)"\]',(cfg/(path+'.luau')).read_text(encoding='utf8'))
 plan[path]=[dict(file='GLB/'+k+'.glb',sha256=digest(root/'GLB'/(k+'.glb')),**fit[k]) for k in names]
assert len(plan['RacePiecesFit'])==4 and len(plan['HatFitV4'])==7
assert set(fit)=={Path(r['file']).stem for rows in plan.values() for r in rows}
(root/'Plan.json').write_text(json.dumps(plan,indent=2))