const fs=require('fs'),assert=require('assert'),path=require('path'),{readPng}=require('../../assets/faces/png.js');
process.chdir(__dirname);
const counts={};
for(const f of fs.globSync('**/*.glb')){
 const b=fs.readFileSync(f),j=JSON.parse(b.subarray(20,20+b.readUInt32LE(12))),dir=f.split(path.sep)[0];
 assert.equal(b.readUInt32LE(8),b.length);
 counts[dir]=(counts[dir]||0)+1;
 for(const m of j.meshes)for(const p of m.primitives){
  let a=j.accessors[p.attributes.POSITION];assert(a.min.concat(a.max).every(Number.isFinite));
  if(dir==='Traits')assert(j.nodes[0].extras.Attachment);
 }
 if(dir==='Motion')assert(j.animations.length===1&&j.animations[0].channels.length>=2)
}
console.log(counts);
assert.equal(Object.keys(require('./Hair/hair_meta.json')).length,49);
for(const id of ['Recruit','Gatherer','Smith','Alchemist']){
 for(const k of ['shirt','pants']){
 let last;
 for(let s=0;s<4;s++){
 const {width,height,rgba}=readPng('Clothes/'+k+'_'+id+'_'+s+'.png');assert(width===585&&height===559);
 if(last){let changed=0;for(let i=3;i<rgba.length;i+=4){assert(rgba[i]<=last[i]);if(rgba[i-3]!==last[i-3])changed++}assert(changed>0)}
 last=rgba
 }
 }}
console.log('32 PNG OK');
for(const f of fs.globSync('UI/*.png')){let {width,height}=readPng(f);if(!f.includes('Interface'))assert([16,64].includes(width)&&[8,16,32].includes(height))}
console.log('UI OK')
