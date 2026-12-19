const fs=require('fs'),assert=require('assert'),crypto=require('crypto')
process.chdir(__dirname)
require('./library.js');require('./rig.js')
fs.mkdirSync('GLB',{recursive:true})
const manifest=[]
function write(race,line,i){
const variant=LIB.races[race].variants[i],nodes=Rig.build(race,line,i)
const file=[race,line,variant.key].join('_')+'.glb',anim={name:'Idle',channels:[],samplers:[]}
const g={asset:{version:'2.0',generator:'Nethermaw Living R6'},scenes:[{nodes:[nodes.length]}],scene:0,nodes:[],meshes:[],materials:[{name:'Cloth',doubleSided:true,pbrMetallicRoughness:{roughnessFactor:.94,metallicFactor:0}}],accessors:[],bufferViews:[],buffers:[],animations:[anim]}
let blocks=[],offset=0
function acc(data,size,idx=false){
 assert(data.length&&data.length%size===0&&data.every(Number.isFinite))
 let raw=Buffer.from(new (idx?Uint32Array:Float32Array)(data).buffer)
 let a={bufferView:g.bufferViews.length,componentType:idx?5125:5126,count:data.length/size,type:['','SCALAR','VEC2','VEC3','VEC4'][size]}
 if(!idx){a.min=Array(size).fill(Infinity);a.max=Array(size).fill(-Infinity);data.forEach((v,j)=>{let k=j%size;a.min[k]=Math.min(a.min[k],Math.fround(v));a.max[k]=Math.max(a.max[k],Math.fround(v))})}
 g.bufferViews.push({buffer:0,byteOffset:offset,byteLength:raw.length});offset+=raw.length;blocks.push(raw)
 return g.accessors.push(a)-1
}
const times=Array.from({length:145},(_,j)=>j/24),input=acc(times,1)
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
 for(const path of ['translation','rotation','scale']){
 let values=times.map(t=>Rig.pose(n,t)[path])
 assert(values[0].every((v,k)=>Math.abs(v-values.at(-1)[k])<1e-6))
 if(!values.some(v=>v.some((x,k)=>Math.abs(x-q[path][k])>1e-5)))continue
 anim.channels.push({sampler:anim.samplers.length,target:{node:j,path}})
 anim.samplers.push({input,output:acc(values.flat(),values[0].length),interpolation:'LINEAR'})
 }
})
g.nodes.push({name:'R6',scale:[.28,.28,.28],rotation:[0,1,0,0],translation:[0,.84,0],children:nodes.flatMap((n,k)=>n.parent?[]:[k]),extras:{race,line,variant:variant.key,concept:i>=4}})
g.buffers.push({byteLength:offset})
let json=Buffer.from(JSON.stringify(g));json=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,32)])
let word=x=>{let b=Buffer.alloc(4);b.writeUInt32LE(x);return b}
let raw=Buffer.concat([Buffer.from('glTF'),word(2),word(28+json.length+offset),word(json.length),Buffer.from('JSON'),json,word(offset),word(0x004e4942),...blocks])
fs.writeFileSync('GLB/'+file,raw)
manifest.push({race,line,variant:variant.key,weight:variant.weight,concept:i>=4,hidden:LIB.races[race].hidden,file,triangles:tris,channels:anim.channels.length,pivots:nodes.map(n=>[n.name,n.parent?.name||'R6',n.p]),sha256:crypto.createHash('sha256').update(raw).digest('hex')})
}
for(let [r,o] of Object.entries(LIB.races))for(let l of o.lines)for(let i=0;i<o.variants.length;i++)write(r,l,i)
assert.equal(manifest.length,94)
fs.writeFileSync('manifest.json',JSON.stringify(manifest,null,2))
console.log(manifest.length,manifest.filter(m=>m.concept).length)