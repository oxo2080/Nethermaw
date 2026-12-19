// Wspólny bufor głębi dla podglądu offline i filmu. Trójkąty mają płaskie cieniowanie.
globalThis.Portrait=function(W,H){
 const depth=new Float32Array(W*H),pixels=new Uint8ClampedArray(W*H*4)
 function matrix(node,t,parent){
  let {rotation:[x,y,z,w],scale:[a,b,c],translation:[u,v,s]}=Rig.pose(node,t)
  const m=[a*(1-2*(y*y+z*z)),b*2*(x*y-z*w),c*2*(x*z+y*w),u,a*2*(x*y+z*w),b*(1-2*(x*x+z*z)),c*2*(y*z-x*w),v,a*2*(x*z-y*w),b*2*(y*z+x*w),c*(1-2*(x*x+y*y)),s]
  if(!parent)return m
  return m.map((_,i)=>{let r=i&12,k=i%4;return parent[r]*m[k]+parent[r+1]*m[k+4]+parent[r+2]*m[k+8]+(k===3?parent[r+3]:0)})
 }
 return function draw(nodes,t,yaw=.3,span=8,focus=.24,light=1){
  pixels.fill(0);depth.fill(Infinity)
  let C=Math.cos(yaw),S=Math.sin(yaw),zoom=W/span
  for(let n of nodes){
   let a=n.a,f=n.f,m=n.m=matrix(n,t,n.parent?.m),p=n.v||(n.v=new Float32Array(a.length))
   for(let i=0;i<a.length;i+=6){
    let x=a[i],y=a[i+1],z=a[i+2]
    let u=x*m[0]+y*m[1]+z*m[2]+m[3],v=x*m[4]+y*m[5]+z*m[6]+m[7]-focus,w=x*m[8]+y*m[9]+z*m[10]+m[11],q=w*C-u*S
    p[i]=W*.5+(u*C+w*S)*zoom;p[i+1]=H*.5-(v*.994+q*.11)*zoom;p[i+2]=(q*.994-v*.11)*zoom
   }
   for(let j=0;j<f.length;j+=3){
    let A=6*f[j],B=6*f[j+1],D=6*f[j+2],x=p[A],y=p[A+1],z=p[A+2],u=p[B]-x,v=p[B+1]-y,w=p[B+2]-z,h=p[D]-x,k=p[D+1]-y,l=p[D+2]-z
    let nz=u*k-v*h
    if(Math.abs(nz)<.00001)continue
    let nx=v*l-w*k,ny=w*h-u*l,inv=Math.sign(nz)/Math.sqrt(nx*nx+ny*ny+nz*nz)
    let sun=Math.max(0,(nx*.48+ny*.7+nz*.54)*inv),rim=Math.max(0,(-nx*.7+ny*.48-nz*.3)*inv)
    let bright=(.56+.61*sun)*light/3
    let r=(a[A+3]+a[B+3]+a[D+3])*bright+rim*19,g=(a[A+4]+a[B+4]+a[D+4])*bright+rim*56,b=(a[A+5]+a[B+5]+a[D+5])*bright+rim*67
    let left=Math.max(0,Math.ceil(x+Math.min(0,u,h))),right=Math.min(W-1,x+Math.max(0,u,h)),top=Math.max(0,Math.ceil(y+Math.min(0,v,k))),bottom=Math.min(H-1,y+Math.max(0,v,k))
    for(let Y=top;Y<=bottom;Y++)for(let X=left;X<=right;X++){
     let e=((X-x)*k-(Y-y)*h)/nz,d=((Y-y)*u-(X-x)*v)/nz
     if(e<-.00001||d<-.00001||e+d>1.00001)continue
     let at=Y*W+X,Z=z+e*w+d*l
     if(Z>=depth[at])continue
     depth[at]=Z;at*=4;pixels[at]=r;pixels[at+1]=g;pixels[at+2]=b;pixels[at+3]=255
    }
   }
  }
  return pixels
 }
}
globalThis.Spin={
 pick:roll=>roll<40?0:roll<70?1:roll<90?2:3,
 sample(t,from,to){
  let p=Math.min(1,Math.max(0,t/2.95)),q=1-(1-p)**2.4,step=12+(to-from+4)%4
  let m=q*step,idx=(from+Math.floor(m+.5))%4
  return {idx,progress:q,angle:.28+Math.PI*2*q,flash:1+.64*Math.exp(-((t-2.95)**2)/.022),offset:m-Math.floor(m+.5)}
 }
}