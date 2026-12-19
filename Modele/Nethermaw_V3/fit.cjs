const fs=require('fs'),path=require('path');
const result={};
for(const file of fs.globSync('../Nethermaw_V2/Traits/*/*Hat*.glb')){
 const b=fs.readFileSync(file),e=20+b.readUInt32LE(12),j=JSON.parse(b.subarray(20,e));
 const a=j.accessors[j.meshes[0].primitives[0].attributes.POSITION],v=j.bufferViews[a.bufferView];
 const vertices=Array.from({length:a.count},(_,i)=>[0,1,2].map(k=>b.readFloatLE(e+8+(v.byteOffset||0)+(a.byteOffset||0)+i*(v.byteStride||12)+k*4)/.28));
 function gap(shift){
  let d=99;
  for(let [x,y,z] of vertices){
   const h=Math.abs(.6+y+shift)-.3,r=Math.hypot(x,z)-.3;
   d=Math.min(d,Math.hypot(Math.max(0,h),Math.max(0,r))+Math.min(0,Math.max(h,r))-.3)
  }return d
 }
 let lo=-.45,hi=0;
 for(let i=0;i<18;i++){const dy=(lo+hi)/2;if(gap(dy)>-.035)hi=dy;else lo=dy}
 const offsetY=+hi.toFixed(4);
 if(offsetY<=-.4)continue;
 result[path.basename(file,'.glb')]={offsetY,before:+gap(0).toFixed(4),after:+gap(offsetY).toFixed(4)}
}
console.log(result);fs.writeFileSync('Bald.json',JSON.stringify(result,null,2))
