const fs=require('fs'),assert=require('assert'),crypto=require('crypto')
process.chdir(__dirname)
require('../Living_R6/library.js');require('../Living_R6/rig.js');require('./motion.js')
fs.mkdirSync('GLB',{recursive:true})
fs.mkdirSync('Parts',{recursive:true})
const parts=[],extras=[],manifest=[],tracks=[],known=new Map()
function write(race,line,i,alternate=false){
const variant=LIB.races[race].variants[i],nodes=Motion.build(race,line,i,{alternate})
const file=[race,line,variant.key].join('_')+'.glb'
const g={asset:{version:'2.0',generator:'Nethermaw Motion R6'},scenes:[{nodes:[nodes.length]}],scene:0,nodes:[],meshes:[],materials:[{name:'Cloth',doubleSided:true,pbrMetallicRoughness:{roughnessFactor:.94,metallicFactor:0}}],accessors:[],bufferViews:[],buffers:[],animations:[]}
let blocks=[],offset=0
function acc(data,size,idx=false){
 assert(data.length&&data.length%size===0&&data.every(Number.isFinite))
 let raw=Buffer.from(new (idx?Uint32Array:Float32Array)(data).buffer)
 let a={bufferView:g.bufferViews.length,componentType:idx?5125:5126,count:data.length/size,type:['','SCALAR','VEC2','VEC3','VEC4'][size]}
 if(!idx){a.min=Array(size).fill(Infinity);a.max=Array(size).fill(-Infinity);data.forEach((v,j)=>{let k=j%size;a.min[k]=Math.min(a.min[k],Math.fround(v));a.max[k]=Math.max(a.max[k],Math.fround(v))})}
 g.bufferViews.push({buffer:0,byteOffset:offset,byteLength:raw.length});offset+=raw.length;blocks.push(raw)
 return g.accessors.push(a)-1
}
let tris=0
nodes.forEach((n,j)=>{
 let pos=[],col=[]
 for(let k=0;k<n.a.length;k+=6){pos.push(...n.a.slice(k,k+3));col.push(...n.a.slice(k+3,k+6).map(x=>Math.pow(x/255,2.2)))}
 assert(n.f.every(x=>x>=0&&x<pos.length/3))
 const q=Rig.pose(n,0),children=nodes.flatMap((m,l)=>m.parent===n?[l]:[])
 let obj={name:n.name,mesh:j,...q}
 if(children.length)obj.children=children
 g.nodes.push(obj)
 g.meshes.push({name:n.name,primitives:[{attributes:{POSITION:acc(pos,3),COLOR_0:acc(col,3)},indices:acc(n.f,1,true),material:0}]})
 tris+=n.f.length/3
})
const clips={}
for(const clip of Motion.clipNames){
 Motion.play(nodes,clip)
 const duration=Motion.duration(line,clip)
 const times=Array.from({length:Math.round(24*duration)+1},(_,k)=>k/24),input=acc(times,1)
 const anim={name:clip,channels:[],samplers:[]}
 g.animations.push(anim)
 const map={}
 nodes.forEach((n,j)=>{
 const q=g.nodes[j]
 for(const path of ['translation','rotation','scale']){
 let values=times.map(t=>Rig.pose(n,t)[path])
 assert(values[0].every((v,k)=>Math.abs(v-values.at(-1)[k])<1e-6))
 if(!values.some(v=>v.some((x,k)=>Math.abs(x-q[path][k])>1e-5)))continue
 const seq=values.map(v=>v.map((x,k)=>+(x-(path==='translation'?n.p[k]-(n.parent?.p[k]||0):0)).toFixed(6)))
 const hash=JSON.stringify(seq)
 if(!known.has(hash)){known.set(hash,tracks.length);tracks.push(seq)}
 ;(map[n.name]??={})[path]=known.get(hash)
 anim.channels.push({sampler:anim.samplers.length,target:{node:j,path}})
 anim.samplers.push({input,output:acc(values.flat(),values[0].length),interpolation:'LINEAR'})
 }
})
clips[clip]={duration,map}
}
g.nodes.push({name:'R6',scale:[.28,.28,.28],rotation:[0,1,0,0],translation:[0,.84,0],children:nodes.flatMap((n,k)=>n.parent?[]:[k]),extras:{race,line,variant:variant.key,concept:i>=4}})
g.buffers.push({byteLength:offset})
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
let word=x=>{let b=Buffer.alloc(4);b.writeUInt32LE(x);return b}
let raw=Buffer.concat([Buffer.from('glTF'),word(2),word(28+json.length+offset),word(json.length),Buffer.from('JSON'),json,word(offset),word(0x004e4942),...blocks])
// Pojedyncze części bez animacji, początek każdej siatki w miejscu obrotu.
nodes.forEach((n,j)=>{
 const name=n.name
 if(alternate?!/Sierpy/.test(name):!(/^(Ear|Tail_|Leaf|Bell|Gill)|_Mount$|_Hat_.*_[LR]$|_BodyBack_|_Sterowki|_Ogon|_Jezyk/.test(name)))return
 if((line==='Ursine'&&name.startsWith('Tail'))||line==='Deepborn')return
 const mesh=g.meshes[j],p=mesh.primitives[0],ids=[p.attributes.POSITION,p.attributes.COLOR_0,p.indices]
 const accessors=ids.map((k,r)=>({...g.accessors[k],bufferView:r}))
 const chunks=ids.map(k=>blocks[g.accessors[k].bufferView])
 let size=0
 const bufferViews=chunks.map(b=>{let byteOffset=size;size+=b.length;return {buffer:0,byteOffset,byteLength:b.length}})
 const {min,max}=accessors[0],center=min.map((x,k)=>(x+max[k])/2)
 const part={asset:g.asset,scenes:[{nodes:[0]}],scene:0,nodes:[{name,mesh:0,children:[1]},{name:'Attachment_'+name}],meshes:[{name,primitives:[{attributes:{POSITION:0,COLOR_0:1},indices:2,material:0}]}],materials:g.materials,accessors,bufferViews,buffers:[{byteLength:size}]}
 let header=Buffer.from(JSON.stringify(part));header=Buffer.concat([header,Buffer.alloc((4-header.length%4)%4,32)])
 const bin=Buffer.concat([Buffer.from('glTF'),word(2),word(28+header.length+size),word(header.length),Buffer.from('JSON'),header,word(size),word(0x004e4942),...chunks])
 const path='Parts/'+line+'_'+variant.key+'_'+name+'.glb'
 fs.writeFileSync(path,bin)
 parts.push({file:path,model:file,alternate,name,parent:n.parent.name,pivot:n.p,attachment:center.map(x=>-x),size:max.map((x,k)=>x-min[k]),sha256:crypto.createHash('sha256').update(bin).digest('hex')})
})
if(alternate){
 for(const c of Object.values(clips))for(const k of Object.keys(c.map))if(!/Sierpy/.test(k))delete c.map[k]
 extras.push({model:file,clips});return
}
fs.writeFileSync('GLB/'+file,raw)
manifest.push({race,line,variant:variant.key,weight:variant.weight,concept:i>=4,hidden:LIB.races[race].hidden,file,triangles:tris,clips,rest:Object.fromEntries(g.nodes.slice(0,-1).map(n=>[n.name,n.rotation])),pivots:nodes.map(n=>[n.name,n.parent?.name||'R6',n.p]),sha256:crypto.createHash('sha256').update(raw).digest('hex')})
}
for(let [r,o] of Object.entries(LIB.races))for(let l of o.lines)for(let i=0;i<o.variants.length;i++)write(r,l,i)
for(let i=0;i<LIB.races.Insectoid.variants.length;i++)write('Insectoid','Mantis',i,true)
fs.writeFileSync('Parts.json',JSON.stringify({parts,extras},null,2));console.log('parts',parts.length)
assert.equal(manifest.length,94)
fs.writeFileSync('manifest.json',JSON.stringify(manifest,null,2))
console.log(manifest.length,manifest.filter(m=>m.concept).length)

fs.writeFileSync('Tracks.json',JSON.stringify({fps:24,tracks}))
console.log('tracks',tracks.length)
