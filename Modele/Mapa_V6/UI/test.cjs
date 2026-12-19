const fs=require('fs'),assert=require('assert'),path=require('path')
const src=fs.readFileSync(path.join(__dirname,'Nethermaw.html'),'utf8').split('<script>')[1].split('</script>')[0]
const nodes={},element=key=>nodes[key]??={style:{setProperty(){}},animate(){},classList:{toggle(){}}}
const document={body:element('body'),querySelector:element,querySelectorAll:()=>[]}
let frame
const runTest=new Function('document','matchMedia','requestAnimationFrame','performance','assert','exists',src+`
for(let p of ['menu','settings','redeem','slots','record','create']){go(p);assert(main.innerHTML.length>100)}
for(r=0;r<3;r++) for(h=0;h<3;h++) for(let i=0;i<4;i++){
 v[r]=i
 assert(exists(img()))
 creator()
 assert(main.innerHTML.includes(names[r][i])&&main.innerHTML.includes(img())&&main.innerHTML.includes(effects[r][i]))
}
r=0;h=0
return {spin,check:i=>{assert(!busy);assert.equal(v[r],i);assert(main.innerHTML.includes(img()));assert(main.innerHTML.includes(effects[r][i]))},toggle:()=>reduce=!reduce}
`)
const test=runTest(document,()=>({matches:false}),cb=>frame=cb,{now:()=>0},assert,f=>fs.existsSync(path.join(__dirname,f)))
const rand=Math.random
for(let round=0;round<2;round++){
 for(let i=0;i<100;i++){
  Math.random=()=>i/100
  test.spin()
  for(let t of [0,500,1650,2900]){let cb=frame;frame=null;if(cb)cb(t)}
  test.check(i<40?0:i<70?1:i<90?2:3)
 }
 test.toggle()
}
Math.random=rand
console.log('OK: 36 portraits, 6 views, 200 rolls')