// Szybki test logiki bez przeglądarki. Używa rzeczywistych skryptów i renderera.
const assert=require('node:assert/strict'),fs=require('fs')
process.chdir(__dirname)
for(const name of ['library','rig','portrait'])require('../Living_R6/'+name+'.js')
const elements={},get=key=>elements[key]??={style:{setProperty(){}},children:[],classList:{toggle(){}},focus(){},showModal(){this.open=true},close(){this.open=false},getContext:()=>({putImageData(){}})}
const document={body:get('body'),querySelector:get,querySelectorAll:()=>[]}
let wait
const code=fs.readFileSync('view.js','utf8')+'\n'+fs.readFileSync('journey.js','utf8')
new Function('assert','document','ImageData','requestAnimationFrame','matchMedia','setInterval','setTimeout','flush',code+`
function check(){
 for(let m of (main.innerHTML+foot.innerHTML).matchAll(/onclick="([^"]+)"/g))new Function(m[1])
}
function yes(){assert(modal.open);$('#yes').onclick()}
check();slots();check();assert.equal(index,1)
stamp({querySelector:document.querySelector},characters[0]);const orig=JSON.stringify(characters[0])
pick(1);start();check();assert.equal(step,3)
opt.hair=4;presetAction(true);go(1);check();spin();let t=roll.start;let dest=roll.to;spin();assert.equal(roll.start,t);frameNow(t+3350);assert.equal(index,dest)
go(6);check();finish();assert.equal(characters[1].opt.hair,4);assert.equal(JSON.stringify(characters[0]),orig)
pick(2);check();go(1);let draft=index;back();go(1);assert.equal(index,draft);go(2);check();burden(2);burden(3);burden(4);burden(5);assert.equal(work.burdens.length,3)
go(3);check();go(4);check();go(5);check();assert(!safeName('<img>'));assert(safeName("Ka-ren"));work.name='Nessa';go(6);finish();assert.equal(characters[2].name,'Nessa')
start();opt.eyes=4;leave();yes();assert.equal(characters[2].opt.eyes,0)
enter();check();travel();pauseMenu();check();exitWorld(false);assert(!modal.open);serverList();assert.equal(screenId,'pause')
world();travel();combat();pauseMenu();assert(reason().includes('combat'));until=0;guard();assert.equal(reason(),'')
serverList();check();requestJoin(2);assert(!modal.open);openOnly=true;fail=true;requestJoin(1);yes();assert(joining);back();assert.equal(screenId,'joining');flush();check();assert.equal(host,0);assert(openOnly);assert.equal(selected,2)
requestJoin(1);yes();flush();assert.equal(host,1);assert.equal(screenId,'world')
pauseMenu();exitWorld(false);yes();assert.equal(screenId,'slots');assert.equal(selected,2)
enter();pauseMenu();exitWorld(true);yes();assert.equal(screenId,'menu')
slots();manage();assert($('#yes').disabled);$('#verify').oninput({target:{value:'NESSA'}});assert(!$('#yes').disabled);yes();assert(!characters[2]);assert.equal(JSON.stringify(characters[0]),orig)
console.log('PASS slots, draft isolation, reroll, creation, discard, guards, failed transfer, retry, return, delete')
`)(assert,document,class{data={set(){}}},()=>{},()=>({matches:false}),()=>{},f=>wait=f,()=>wait())