// Lokalne delty ruchu względem punktów w manifest.json. Bez zależności od formatu importera.
const fs=require('fs')
process.chdir(__dirname)
require('./library.js');require('./rig.js')
const tracks=[],bindings={},lookup=new Map()
for(const m of require('./manifest.json')){
 let i=LIB.races[m.race].variants.findIndex(v=>v.key===m.variant)
 let binding=bindings[m.file]={}
 for(const n of Rig.build(m.race,m.line,i)){
 if(!n.motion)continue
 let frames=Array.from({length:145},(_,j)=>{
 let v=Rig.pose(n,j/24)
 return [...v.translation.map((x,k)=>x-n.p[k]+(n.parent?.p[k]||0)),...v.rotation,...v.scale].map(x=>+x.toFixed(6))
 })
 let key=JSON.stringify(frames)
 if(!lookup.has(key)){lookup.set(key,tracks.length);tracks.push(frames)}
 binding[n.name]=lookup.get(key)
 }
}
fs.writeFileSync('Motion.json',JSON.stringify({fps:24,seconds:6,layout:'dx dy dz qx qy qz qw sx sy sz',tracks,bindings}))
console.log(tracks.length,Object.keys(bindings).length)