// Odczyt lokalnych siatek i konfiguracji, bez uruchamiania Luau.
const fs=require('fs'),z=require('zlib'),assert=require('assert')
process.chdir(__dirname)
const config=n=>fs.readFileSync('../../src/shared/Config/'+n+'.luau','utf8')
const races={},strings=config('Strings'),ideas=[['CoalScribe','Bellmarked'],['Frostmane','Cinderstripe'],['EchoEye','Inkvein'],['Glassfin','Brinecrest'],['Lacquerwing','Ashwing'],['Sporebell','Foxfire'],['Thornwake','Winterbud'],['Smokeglass','Faultline'],[]]
const colors=['bd8351 985643 369e94 9756e4 504961 eab95c','c47832 a0825a f0f0eb 30243e 9ce1ef cd4729','d6d6de 536185 b0bac4 ffe696 87fbfe 463864','e66e5a 829055 ebe6f0 3cdcd2 98e7f2 e4da9e','745643 3c96a0 973439 d4aa3c d0294c a7a5a2','e1e1d7 aa3228 3cc8be 9953d4 f8b779 39eaca','568038 c85a28 f082b4 afa6f7 9a344a eaf9ff','e1ebf0 965ad2 332943 8cf0ff 986449 f5bc42','787880 963d46 c81e28 683999']
let j=0
for(const [,id,body,list] of config('Races').matchAll(/id = "(\w+)",\s*hidden = ([\s\S]*?)variants = variants\((.*?)\)/g)){
 const lines=body.match(/lineages = \{(.*?)\}/)?.[1].match(/\w+/g)||[id]
 const variants=list.match(/\w+/g).concat(ideas[j]).map((key,i)=>{
 const row=strings.match(new RegExp('\\b'+key+' = table.freeze\\(\\{\\s*name = "([^"]+)",\\s*passive = "([^"]+)"'))
 if(i<4)assert(row,key)
 return {key,name:row?.[1]||(key==='EchoEye'?'Echo-Eye':key.replace(/([a-z])([A-Z])/g,'$1 $2')),effect:row?.[2]||'Concept only · No passive',color:colors[j].split(' ')[i],weight:[40,30,20,10,0,0][i]}
 })
 races[id]={lines,variants,hidden:body.startsWith('true')};j++
}
assert.equal(j,9)
function pixels(b){
 const w=b.readUInt32BE(16),h=b.readUInt32BE(20),c=b[25]===6?4:3,parts=[]
 assert(b[24]===8&&[2,6].includes(b[25])&&b[28]===0)
 for(let p=8;p<b.length;){let n=b.readUInt32BE(p);if(b.toString('ascii',p+4,p+8)==='IDAT')parts.push(b.subarray(p+8,p+8+n));p+=n+12}
 const raw=z.inflateSync(Buffer.concat(parts)),out=Buffer.alloc(w*h*c)
 let k=0
 for(let y=0;y<h;y++){let f=raw[k++];for(let x=0;x<w*c;x++){
 let i=y*w*c+x,a=x<c?0:out[i-c],d=out[i-w*c]||0,e=x<c?0:out[i-w*c-c]||0,m=a+d-e,u=Math.abs(m-a),v=Math.abs(m-d),s=Math.abs(m-e)
 out[i]=raw[k++]+[0,a,d,(a+d)>>1,u<=v&&u<=s?a:v<=s?d:e][f]
 }}
 return (u,v)=>{let i=(Math.min(w-1,Math.floor(u*w))+w*Math.min(h-1,Math.floor(v*h)))*c;return [...out.subarray(i,i+3)]}
}
const lib={}
function read(file,hair){
 const b=fs.readFileSync(file),n=b.readUInt32LE(12),g=JSON.parse(b.toString('utf8',20,20+n))
 const view=id=>{let v=g.bufferViews[id],o=28+n+(v.byteOffset||0);return b.subarray(o,o+v.byteLength)}
 function data(id){let a=g.accessors[id],buf=view(a.bufferView),T={5126:Float32Array,5123:Uint16Array,5125:Uint32Array}[a.componentType];return new T(buf.buffer,buf.byteOffset+(a.byteOffset||0),a.count*({VEC2:2,VEC3:3}[a.type]||1))}
 const sample=pixels(view(g.images[0].bufferView))
 for(let node of g.nodes){
 let p=g.meshes[node.mesh].primitives[0],pos=data(p.attributes.POSITION),uv=data(p.attributes.TEXCOORD_0),idx=data(p.indices),arr=[]
 for(let i=0;i<pos.length;i+=3){
 let [x,y,z]=pos.slice(i,i+3),[r,g,b]=sample(uv[i/3*2],uv[i/3*2+1])
 if(hair){x*=1.09;z*=1.09;y+=.1;if(z<-.31&&Math.abs(x)<.61&&y<.45)y=.45-(.45-y)*.34;r=g=b=160+(r+g+b)/9}
 else [x,y,z]=[x,y,z].map((v,k)=>(v+node.translation[k])/.28)
 arr.push(...[x,y,z].map(v=>Math.round(v*1000)/1000),Math.round(r),Math.round(g),Math.round(b))
 }
 lib[node.name]={a:arr,f:Array.from(idx)}
 }
}
for(const f of fs.readdirSync('../Relikty_Popiolu_II/Zestawy'))if(f.endsWith('.glb'))read('../Relikty_Popiolu_II/Zestawy/'+f,false)
const styles='Messy Bob Spiky Crop Braided Ponytail Wolf Wild Hime Bun Long Mohawk'.split(' ')
for(const f of styles)read('../../assets/hair/hair_'+f+'.glb',true)
fs.writeFileSync('library.js','globalThis.LIB='+JSON.stringify({races,styles,lib}))
console.log(Object.keys(lib),Object.keys(races))
