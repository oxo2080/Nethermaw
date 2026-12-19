const assert=require('node:assert/strict'),fs=require('fs'),crypto=require('crypto')
process.chdir(__dirname)
require('./library.js');require('./rig.js');require('./portrait.js')
let manifest=require('./manifest.json'),checks=require('./Check.json')
assert.equal(checks.length,94)
const digest=b=>crypto.createHash('sha256').update(b).digest('hex')
const draw=Portrait(224,224),seen=new Set()
for(let [r,d] of Object.entries(LIB.races))for(let line of d.lines){
 let images=new Set()
 for(let i=0;i<d.variants.length;i++){
 const v=d.variants[i],f=r+'_'+line+'_'+v.key+'.glb',m=manifest.find(e=>e.file===f)
 assert(m&&m.weight===v.weight&&checks.find(e=>e.file===f&&e.moving>3))
 assert.equal(digest(fs.readFileSync('GLB/'+f)),m.sha256)
 const n=Rig.build(r,line,i)
 let image=digest(draw(n,.25,.3,9.5))
 assert.notEqual(image,digest(draw(n,1.44,.3,9.5)),f)
 images.add(image);seen.add(f)
 const other=Rig.build(r,line,i,{alternate:1,noHat:1,collar:1,hair:12,coat:3,eyes:2,mark:3})
 assert(other.every(k=>k.a.every(Number.isFinite)))
 for(let j=0;j<4;j++)assert.equal(Spin.sample(3.2,i%4,j).idx,j)
 }
 assert.equal(images.size,d.variants.length,line)
}
assert.equal(seen.size,94)
for(let i=0;i<=12;i++)Rig.build('Human','Human',0,{hair:i})
let odds=[0,0,0,0];for(let i=0;i<10000;i++)odds[Spin.pick(i/100)]++
assert.deepEqual(odds,[4000,3000,2000,1000])
// Test sterowania na zastępczym DOM.
const els={},get=k=>els[k]??={style:{setProperty(){}},children:[],classList:{add(){}},getContext:()=>({putImageData(){}}),toDataURL:()=>''}
const document={body:get('body'),querySelector:get,querySelectorAll:()=>[]}
const script=fs.readFileSync('Nethermaw.html','utf8').split('<script>')[1].split('</script>')[0]
new Function('document','matchMedia','ImageData','requestAnimationFrame','assert',script+`
slots();openDraft(true);spin();let tick=roll.start;let dest=roll.to;frameNow(tick+1633);frameNow(tick+3340)
assert.equal(index,dest);assert.equal($('#name').textContent,db[race].variants[dest].name)
assert.equal($('#passive').textContent,db[race].variants[dest].effect)
keep();openDraft(true);assert.equal(index,dest);reduce=true;spin();assert(!roll)
`)(document,()=>({matches:false}),class{data={set(){}}},()=>{},assert)
console.log('PASS 94 models, idle, unique variants by lineage, 13 hair choices, odds, selection, spin, draft')