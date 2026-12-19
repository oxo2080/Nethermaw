from pathlib import Path
import numpy as np,json,struct,re
root=Path(__file__).resolve().parent
models=root.parent
config=models.parent/'src/shared/Config'
v2=models/'Nethermaw_V2/Traits'
src=models/'Relikty_Popiolu_II/GLB'
old=json.loads((models/'Nethermaw_V3/Bald.json').read_text())
def points(file):
 b=file.read_bytes();e=20+struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:e])
 p=g['meshes'][0]['primitives'][0]
 a=g['accessors'][p['attributes']['POSITION']];v=g['bufferViews'][a['bufferView']]
 return np.unique(np.ndarray((a['count'],3),'<f4',b,e+8+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',12),4)).astype(float)/.28,axis=0)
def gap(q):
 h=np.abs(q[...,1])-.30;r=np.hypot(q[...,0],q[...,2])-.30
 return np.hypot(np.maximum(0,h),np.maximum(0,r))+np.minimum(0,np.maximum(h,r))-.30
tracks=(config/'PassiveMotion.luau').read_text(encoding='utf8').split('local Bindings:')[0]
def component(c):
 a=re.findall(c+r' = \{([^}]+)\}',tracks)[1]
 return np.array([float(i) for i in a.split(',') if i.strip()])
x,y,z=map(component,['qx','qy','qz'])
assert len(x)==len(y)==len(z)==49
w=np.sqrt(1-x*x-y*y-z*z)
M=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]).transpose(2,1,0)
pivot=np.array([0,.51,0])
def cycle(q):
 return gap((q-pivot)@M+pivot)
def score(q):
 d=cycle(q)
 return max(d[:,q[:,0]*s>=0].min(axis=1).max() for s in (-1,1))
# Wciągnięcie nasady w kierunku środka głowy. Poza zakresem geometria pozostaje bez zmian.
def warp(q,d):
 r=np.linalg.norm(q,axis=1,keepdims=True)
 u=np.clip((1.42-r)/.48,0,1)
 return q*(1-d*u*u*(3-2*u)/np.maximum(.001,r))
def correction(q,apply):
 low=0.;high=.48
 for _ in range(13):
  mid=(low+high)/2
  if score(apply(q,mid))>-.06:low=mid
  else:high=mid
 return round(high+.0001,4)
def fit(f,out):
 b=f.read_bytes();e=20+struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:e])
 buf=bytearray(b[e:]);assert len(g['meshes'][0]['primitives'])==1
 prim=g['meshes'][0]['primitives'][0]
 def data(attr):
  a=g['accessors'][prim['attributes'][attr]];v=g['bufferViews'][a['bufferView']]
  return a,np.ndarray((a['count'],3),'<f4',buf,8+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',12),4))
 a,vs=data('POSITION');_,ns=data('NORMAL')
 q=points(f)+[0,.6,0]
 d=correction(q,warp)
 t=vs.astype(float)/.28+[0,.6,0]
 jac=np.stack([(warp(t+v,d)-warp(t-v,d))/.0002 for v in np.eye(3)*.0001],axis=1)
 assert np.min(np.linalg.det(jac))>.02
 normals=np.linalg.solve(jac,ns[:,:,None])[:,:,0]
 ns[:]=normals/np.linalg.norm(normals,axis=1)[:,None]
 assert np.isfinite(ns).all()
 vs[:]=(warp(t,d)-[0,.6,0])*.28
 a['min']=vs.min(0).tolist();a['max']=vs.max(0).tolist()
 h=json.dumps(g,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
 out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,20+len(h)+len(buf),len(h),b'JSON')+h+buf)
 def vec(v):return v.astype(float).round(6).tolist()
 size=vec((vs.max(0)-vs.min(0))/.28);center=vec((vs.max(0)+vs.min(0))/.56)
 check=points(out)+[0,.6,0]
 assert score(check)<-.059
 # Dla pionowych mocowań policz też prosty wariant bez ponownego importu.
 dy=correction(q,lambda a,y:a-[0,y,0])
 quick=None if dy>.36 or score(q-[0,dy,0])>-.059 else -dy
 return dict(attachment='HatAttachment',center=center,size=size,source=str(f.relative_to(models).as_posix()),before=round(float(score(q)),4),after=round(float(score(check)),4),quickY=quick,radial=d)
if __name__=='__main__':
 dest=root/'GLB';dest.mkdir(exist_ok=True)
 report={}
 for base in sorted(src.glob('*/*Hat*.glb')):
  v=v2/base.parent.name/base.name
  report[base.stem]=fit(v if v.exists() else base,dest/base.name)
  print(base.stem,report[base.stem]['quickY'],report[base.stem]['after'])
 (root/'Fit.json').write_text(json.dumps(report,indent=2))
