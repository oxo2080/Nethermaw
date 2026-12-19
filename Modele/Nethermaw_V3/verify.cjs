const fs=require('fs'),path=require('path'),assert=require('assert'),{readPng}=require('../../assets/faces/png.js')
process.chdir(__dirname)
for(const name of ['Recruit','Smith','Gatherer','Alchemist'])for(const kind of ['shirt','pants']){
 let last;
 for(let i=0;i<4;i++){
 const file='Clothes/'+kind+'_'+name+'_'+i+'.png',p=readPng(file);
 assert(p.width===585&&p.height===559)
 if(!i)assert(p.rgba.equals(readPng('../Nethermaw_V2/'+file).rgba));
 if(last){
 let delta=0;
 for(let a=3;a<p.rgba.length;a+=4){assert(p.rgba[a]<=last[a]);if(i===1||kind==='shirt'&&a<585*270*4)assert(p.rgba[a]===last[a]);if(p.rgba[a-3]!==last[a-3])delta++}
 assert(delta>0)
 }
 last=p.rgba
 }
}
console.log("32 tekstury, 8 zgodnych baz, ciaglosc alfa OK")
for(const f of fs.globSync('../Nethermaw_V2/UI/*.png')){
 if(f.includes('Interface'))continue
 const a=readPng(f),b=readPng('UI/'+path.basename(f));assert(a.width===b.width&&a.height===b.height)
}
const lum=c=>c.slice(0,3).map(v=>v/255).reduce((s,u,i)=>s+[.2126,.7152,.0722][i]*(u<=.04045?u/12.92:((u+.055)/1.055)**2.4),0)
for(const f of fs.globSync('UI/Fill_*.png')){
 if(f.includes('Empty'))continue
 const c=readPng(f).rgba.slice((3*16+6)*4),ratio=(lum([...c])+.05)/(lum([39,38,52])+.05);assert(ratio>=4.5);console.log(f,ratio.toFixed(2))
}
for(const f of fs.globSync('Forest/*.glb')){
 const b=fs.readFileSync(f),j=JSON.parse(b.subarray(20,20+b.readUInt32LE(12)))
 assert(b.readUInt32LE(8)===b.length&&j.images[0].bufferView!==undefined)
 let tris=0;for(let m of j.meshes)for(let p of m.primitives){assert(p.attributes.TEXCOORD_0!==undefined);tris+=j.accessors[p.indices].count/3}
 console.log(f,tris,j.meshes.length)
}
for(const f of ['Menu','Slots','Outfit','Hud']){let b=fs.readFileSync(f+'.png');assert(b.readUInt32BE(16)===1440&&b.readUInt32BE(20)===810)}
console.log("UI i 4 plansze OK")