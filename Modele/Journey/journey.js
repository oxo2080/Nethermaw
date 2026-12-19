// Stan demonstracyjny znika po zamknięciu strony. Żadnych połączeń z usługami gry.
const modal=$('dialog'),base={...opt},races=Object.keys(db).filter(k=>!db[k].hidden)
const outfits=['Guild Recruit','Gatherer',"Smith's Apprentice","Alchemist's Apprentice"]
const characters=[
 {name:'Eira',race:'Insectoid',line:'Moth',index:1,opt:{...base},burdens:[1],outfit:0,level:14,whistle:'Copper',camp:'Bright Grove Camp',record:'Duskwood',time:'6h 42m'},
 {name:'Rowan',race:'Beastkin',line:'Lupine',index:0,opt:{...base,hair:2,coat:3},burdens:[0,3],outfit:1,level:6,whistle:'Ash',camp:'The Brink',record:'Brightgrove',time:'1h 18m'}
]
let screenId='',selected=0,unlocked=3,step=0,work=null,preset=null,baseline='',light=0,zone='camp',until=0,fromScreen='',openOnly=false,fail=false,joining=false,host=0
const servers=[['Ashfall',12,24],['Mist Hollow',17,24],['Lantern Rest',24,24],['Ironroot',6,24]]
const rollDrafts={}
const steps=['Origin','Variant','Burdens','Appearance','Outfit','Name','Review']
const safeName=s=>/^[\p{L}][\p{L} '\-]{2,19}$/u.test(s.trim())
const button=(txt,fn,cls='',disabled=false)=>`<button class="${cls}" onclick="${fn}" ${disabled?'disabled':''}>${txt}</button>`
const info=(title,value)=>`<div class="row datum"><small>${title}</small><span>${value}</span></div>`
function confirmBox(title,body,yes,fn,extra=''){
 const previous=document.activeElement
 modal.innerHTML=`<small>Nethermaw</small><h2>${title}</h2><p>${body}</p>${extra}<div class="row"><button id="no" autofocus>Cancel</button><button id="yes" class="primary">${yes}</button></div>`
 modal.showModal();$('#no').onclick=()=>modal.close()
 modal.onclose=()=>{if(previous?.isConnected)previous.focus()}
 $('#yes').onclick=()=>{modal.close();fn()}
}
function page(id,body,help=''){
 screenId=id;edit=false;drag=null
 document.body.className=(id==='menu'?'':'inner ')+id+(reduce?' reduce':'')
 $('header span').textContent='Offline preview   /   '+servers[host][0]
 main.innerHTML=body
 foot.innerHTML=button('←  Back','back()')+'<span>'+help+'</span>'
}
function menu(){
 page('menu',`<section class="home"><img class="brand" src="../Nethermaw_V3/Brand/Nethermaw.png" alt="Nethermaw"><p>The deeper you go, the worse it gets.</p><nav>${button('Play','slots()','primary')}${button('Redeem code','code()')}${button('Settings','settings()')}</nav><img class="sigil" src="../Nethermaw_V3/UI/Sigil.png"></section>`)
 foot.innerHTML='';$('nav button').focus({preventScroll:true})
}
function settings(){
 confirmBox('Settings','Reduce motion pauses the character and skips the spin animation.','Apply',()=>{reduce=$('#reduced').checked;document.body.classList.toggle('reduce',reduce);still=''},`<label class="inline"><input id="reduced" type="checkbox" ${reduce?'checked':''}> Reduce motion</label>`)
}
function code(){
 confirmBox('Redeem code','BRINK unlocks one mock slot for this preview only.','Redeem',()=>{if(unlocked===3)unlocked++;slots()},'<input id="code" placeholder="Preview code" maxlength="24">')
 $('#yes').disabled=true;$('#code').oninput=e=>$('#yes').disabled=e.target.value.trim().toUpperCase()!=='BRINK'||unlocked!==3
}
function stage(){
 return `<div class="stage"><canvas id="figure" width="660" height="660" aria-label="Animated character"></canvas><div class="row" id="controls">${button('◀','yaw-=.58')}${button('Turn','yaw+=Math.PI')}${button('▶','yaw+=.58')}${button(zoom?'Full body':'Face detail',"zoom=!zoom;this.textContent=zoom?'Full body':'Face detail'")}${button(['Neutral','Campfire','Depths'][light],'light=(light+1)%3;lighting()','lit')}${button(reduce?'Animate':'Pause','reduce=!reduce;document.body.classList.toggle(\'reduce\',reduce);this.textContent=reduce?\'Animate\':\'Pause\'')}</div></div>`
}
function lighting(){
 $('#figure').style.filter=['','sepia(.38) saturate(1.35) brightness(1.08)','hue-rotate(27deg) brightness(.77) saturate(.8)'][light]
 $('.lit').textContent=['Neutral','Campfire','Depths'][light]
}
function preview(){
 cache.clear();still='';edit=true;lighting()
 const c=$('#figure')
 c.onpointerdown=e=>{if(!roll){drag=e.clientX;c.setPointerCapture(e.pointerId)}}
 c.onpointermove=e=>{if(drag!==null&&!roll){yaw+=(e.clientX-drag)*.016;drag=e.clientX}}
 c.onpointerup=c.onlostpointercapture=c.onpointercancel=()=>drag=null
 frameNow(performance.now())
}
function loadLook(p){race=p.race;line=p.line;index=p.index;opt={...p.opt}}
const badges=new WeakMap()
function stamp(card,v){
 let pic=badges.get(v)
 if(!pic){
  let n=Rig.build(v.race,v.line,v.index,v.opt)
  pic=new ImageData(144,144);pic.data.set(Portrait(144,144)(n,.5,.18,3.8,1.33))
  badges.set(v,pic)
 }
 card.querySelector('canvas').getContext('2d').putImageData(pic,0,0)
}
function slots(focus=true){
 if(roll||joining)return
 const p=characters[selected],first=characters.findIndex(x=>!x),free=first<0?characters.length:first
 zoom=false;yaw=.28
 const cards=repeat(4,i=>{
  let v=characters[i],active=i===selected,blank=i===free&&i<unlocked
  return `<button class="card ${v?'filled':''} ${active?'chosen':''}" aria-pressed="${active}" ${v||blank?'':'disabled'} onclick="pick(${i})"><small>Slot 0${i+1} ${active?'◆':''}</small>${v?'<canvas class="bust" width="144" height="144" aria-hidden="true"></canvas>':''}<strong>${v?v.name:blank?'+ New character':i>=unlocked?'Locked':'Empty'}</strong><span>${v?v.line+' · Lv. '+v.level+' · '+v.whistle:blank?'Available':i>=unlocked?'Extra slot':'Available later'}</span></button>`
 })
 let data=p?`<small>${p.race} &nbsp; / &nbsp; ${db[p.race].variants[p.index].name}</small><h2>${p.name}</h2>${info('Return to',p.camp)}${info('Deepest',p.record)}${info('Played',p.time)}<div class="actions">${button('Enter world','enter()','primary')}${button('Customize','start()')}${button('Change server','serverList()')}${button('Manage','manage()')}</div>`:`<small>Slot 0${selected+1}</small><h2>First descent</h2><p>Choose your origin and prepare for the expedition.</p>${button('Create character','start()','primary save')}`
 page('slots',`<section><div class="row"><h2>Choose your character</h2><small>${characters.filter(Boolean).length} / ${unlocked} unlocked</small></div><div class="roster">${cards}</div><div class="workshop"><article>${data}</article>${p?stage():'<div class="emptycrest"><img src="../Nethermaw_V3/UI/Sigil.png" alt=""></div>'}</div></section>`,'A / D   Select    ·    Enter   Choose    ·    Q / E   Rotate')
 if(p){loadLook(p);preview()}
 document.querySelectorAll(".card").forEach((el,i)=>{if(characters[i])stamp(el,characters[i])})
 if(focus)$('.chosen')?.focus({preventScroll:true})
}
function pick(i){if(!characters[i]){selected=i;start()}else if(i===selected)enter();else{selected=i;slots()}}
function manage(){
 const p=characters[selected]
 confirmBox('Delete '+p.name+'?','This removes this demo slot and its expedition progress. Type '+p.name+' to confirm.','Delete slot',()=>{characters[selected]=null;selected=characters.findIndex(Boolean);if(selected<0)selected=0;slots()},'<input id="verify" placeholder="Character name" maxlength="20">')
 $('#yes').disabled=true;$('#verify').oninput=e=>$('#yes').disabled=e.target.value.toLowerCase()!==p.name.toLowerCase()
}
function start(){
 let current=characters[selected]
 work=current?structuredClone(current):{name:'',race:'Human',line:'Human',index:0,opt:{...base},burdens:[],outfit:0,level:1,whistle:'Ash',camp:'The Brink',record:'The Brink',time:'0m'}
 loadLook(work);work.rolls={[race]:index};if(!current)work.rolls=rollDrafts
 step=current?3:0;baseline=state();creator()
}
function state(){return JSON.stringify([race,line,index,opt,work.burdens,work.outfit,work.name])}
function presetAction(save){
 const keys=['hair','tint','mark','brow','eyes','skin']
 if(save)preset={race,line,opt:Object.fromEntries(keys.map(k=>[k,opt[k]]))}
 else if(preset?.race===race&&preset.line===line)Object.assign(opt,preset.opt)
 creator();$('#hint').textContent=save?'Look stored for '+line+' in this session.':'Look applied. Variant unchanged.'
}
function go(k){
 if(roll)return
 if(k===1&&work.rolls[race]===undefined)work.rolls[race]=Spin.pick(Math.random()*100)
 index=work.rolls[race]??0
 step=k;creator()
}
function settle(){work.rolls[race]=index;creator()}
function requestRoll(){
 confirmBox('Reroll variant?','Free preview. Changes only this draft. Odds are 40%, 30%, 20% and 10%.','Reroll',spin)
}
function burden(i){
 let list=work.burdens
 if(list.includes(i))list.splice(list.indexOf(i),1)
 else if(list.length<3)list.push(i)
 creator();document.querySelectorAll('.burden')[i]?.focus()
}
function creator(){
 const existing=!!characters[selected],data=db[race],crystal=race==='Crystalkin',special=['Mantis','Beetle'].includes(line)
 const seq=existing?[3,1,6]:[0,1,2,3,4,5,6],pos=seq.indexOf(step)
 let body='',valid=true
 if(step===0)body=`<div class="fields">${field('race','Race',races,races.indexOf(race))}${field('line','Lineage',data.lines,data.lines.indexOf(line),data.lines.length===1)}</div><p>Race and lineage become permanent when you finish.</p>`
 if(step===1)body=`<div class="row"><b>Chance</b><span id="tier"></span></div><div id="track"></div><div class="row result"><div><h3 id="name"></h3><p id="passive"></p></div>${button('↻ Reroll','requestRoll()')}</div>${data.variants.slice(0,4).map(v=>info(v.name,v.weight+'%')).join('')}<a id="model" hidden></a>`.replace('<button','<button id="spin"')
 if(step===2){
  valid=work.burdens.length>0
  body=`<p>Choose 1–3 permanent burdens. Extra XP +${Math.max(0,work.burdens.length-1)*5}%</p><div class="burdenList">${burdens.map(([name,minus,plus],i)=>`<button class="burden ${work.burdens.includes(i)?'selected':''}" aria-pressed="${work.burdens.includes(i)}" onclick="burden(${i})" ${work.burdens.length===3&&!work.burdens.includes(i)?'disabled':''}>${work.burdens.includes(i)?'✓ ':''}${name}<span>${minus}</span><span>${plus}</span></button>`).join('')}</div>`
 }
 if(step===3)body=`<div class="fields">
 ${field('hair','Hair',[...LIB.styles,'Bald'],opt.hair,crystal)}
 ${field('tint','Hair color',['Raven','Copper','Silver','Midnight','Wheat','Storm'],opt.tint,crystal)}
 ${field('mark','Mark',['None','Slash scars','Veins','Freckles'],opt.mark)}
 ${field('eyes','Eyes',['Jade','Amber','Lilac','Ice','Fern','Ruby'],opt.eyes)}
 ${field('brow','Brow',['Fierce','Gentle'],opt.brow)}
 ${field('skin','Skin',['Bronze','Umber','Sand','Walnut'],opt.skin,!['Human','Beastkin','Insectoid','Stoneheart'].includes(race))}
 ${['Reptilian','Avian','Moth','Spider','Mantis','Beetle'].includes(line)?field('collar','Collar',['Lineage','Scarf'],opt.collar)+field('noHat','Headpiece',['Show','Hide'],opt.noHat):''}
 ${special?field('alternate','Trait',line==='Mantis'?['Wings','Sickles']:['Whiskers','Mandibles'],opt.alternate):''}</div>
 <div class="choices">${button('Save look','presetAction(true)')}${button('Load look','presetAction(false)','',preset?.race!==race||preset.line!==line)}</div>
 <p id="hint">${preset?'Saved look · '+preset.line+'. ':''}Variant colors take priority.${existing?' Origin and outfit are locked.':''}</p>`
 if(step===4)body=`<div class="fields">${field('outfit','Starter outfit',outfits,work.outfit)}${field('coat','Coat color',['Sea','Mulberry','Slate','Moss','Rust','Ink'],opt.coat)}</div><p>Colors are shown on a shared preview coat.</p>`
 if(step===5){valid=safeName(work.name);body=`<label>Character name<input id="nickname" value="${work.name.replace(/[^\p{L} '\-]/gu,'')}" maxlength="20"></label><p>3–20 letters, spaces, apostrophes or hyphens. Start with a letter.</p>`}
 if(step===6)body=info('Name',work.name)+info('Origin',line)+info('Variant',data.variants[index].name)+info('Burdens',work.burdens.map(j=>burdens[j][0]).join(', '))+info('Outfit',outfits[work.outfit])+'<p>Preview only · Saved until the page closes.</p>'
 page('creator',`<section class="workshop"><article><small>Slot 0${selected+1} &nbsp; / &nbsp; ${existing?'Customize':'New character'} · ${pos+1} of ${seq.length}</small><div class="progress">${seq.map((k,i)=>`<i class="${i<=pos?'done':''}"></i>`).join('')}</div><h2>${steps[step]}</h2>${body}
 <div class="choices">${button('Back','back()')}<button id="next" class="primary" onclick="${step===6?'finish()':'go('+seq[pos+1]+')'}" ${valid?'':'disabled'}>${step===6?'Confirm':'Next →'}</button></div></article>${stage()}</section>`)
 foot.innerHTML=button('Exit creator','leave()')+'<span>Q / E   Rotate   ·   Esc   Back</span>'
 if(step===5)$('#nickname').oninput=e=>{work.name=e.target.value;$('#next').disabled=!safeName(work.name)}
 if(step===1)show(index)
 document.querySelectorAll('select').forEach(el=>el.onchange=()=>{
  let k=el.dataset.key,v=+el.value
  if(k==='race'){race=races[v];line=db[race].lines[0];index=work.rolls[race]??0;opt.alternate=opt.noHat=opt.collar=0}
  else if(k==='line'){line=data.lines[v];opt.alternate=opt.noHat=opt.collar=0}
  else if(k==='outfit'){work.outfit=v;opt.coat=[0,3,4,1][v]}
  else opt[k]=v
  creator();document.querySelector('[data-key="'+k+'"]')?.focus()
 })
 preview()
}
function finish(){
 if(!safeName(work.name)||!work.burdens.length||work.burdens.length>3||step!==6||index>3)return
 let {rolls,...record}=work
 characters[selected]={...record,name:record.name.trim(),race,line,index,opt:{...opt}}
 for(let k in rollDrafts)delete rollDrafts[k];work=null;slots()
}
function leave(){
 if(state()===baseline){slots();return}
 confirmBox('Discard changes?','The selected slot will stay unchanged.','Discard',()=>slots())
}
function enter(){
 if(!characters[selected])return
 zone='camp';until=0;world()
}
function reason(){
 let n=Math.ceil((until-Date.now())/1000)
 return n>0?'In combat · '+n+'s':zone==='wild'?'Return to The Brink or a camp.':''
}
function world(){
 let p=characters[selected]
 page('world',`<section class="scene"><div class="panel"><small>Expedition preview · ${p.name}</small><h2>${zone==='wild'?'On the trail':p.camp}</h2><p id="guard"></p>${button('Expedition menu','pauseMenu()','primary save')}<div class="choices">${button(zone==='camp'?'Leave camp':'Return to camp','travel()')}${button('Test combat · 15s','combat()')}</div></div></section>`)
 foot.innerHTML='<span>Esc · Expedition menu</span><span>Simulation only</span>';guard()
}
function combat(){until=Date.now()+15000;guard()}
function travel(){zone=zone==='camp'?'wild':'camp';world()}
function guard(){
 if(!['world','pause'].includes(screenId))return
 const lock=reason()
 $('#guard').textContent=lock||'Safe area · Travel available'
 document.querySelectorAll('.travel').forEach(el=>el.disabled=!!lock)
}
function pauseMenu(){
 page('pause',`<article class="modal"><small>${characters[selected].name} · ${servers[host][0]}</small><h2>Expedition</h2><p id="guard"></p>${button('Resume','world()','primary save')}${button('Settings','settings()','save')}${button('Change character','exitWorld(false)','save travel')}${button('Change server','serverList()','save travel')}${button('Main menu','exitWorld(true)','save travel')}</article>`,'The world keeps running')
 guard()
}
function exitWorld(home){
 if(reason())return
 confirmBox(home?'Return to main menu?':'Change character?','Next entry · '+characters[selected].camp,'Continue',()=>{if(!reason())home?menu():slots();else guard()})
}
function serverList(){
 if(screenId==='pause'&&reason())return
 fromScreen=screenId;showServers()
}
function showServers(error='',retry=-1){
 let p=characters[selected]
 page('servers',`<article class="serverbook"><small>${p.name} · ${p.camp}</small><h2>Change server</h2>
 <p>Simulated servers · No live connection</p>
 <div class="row"><label class="inline"><input type="checkbox" ${openOnly?'checked':''} onchange="openOnly=this.checked;showServers()">Open only</label>${button('Refresh','refreshList()')}</div>
 ${servers.map(([name,count,max],k)=>k!==host&&openOnly&&count>=max?'':`<div class="row datum"><div><h3>${name}</h3><span>${count} / ${max} players</span></div>${button(k===host?'Current':count>=max?'Full':'Join','requestJoin('+k+')',k===host?'selected':'',k===host||count>=max)}</div>`).join('')}
 <label class="inline"><input type="checkbox" ${fail?'checked':''} onchange="fail=this.checked">Simulate next transfer failure</label>
 <p role="status">${error}</p>${retry>=0?button('Retry','requestJoin('+retry+')','primary save'):''}</article>`,'Back returns to the same character')
}
function refreshList(){servers.forEach((s,i)=>{if(i!==host&&s[1]!==s[2])s[1]=Math.min(s[2]-1,Math.max(1,s[1]+(Math.random()<.5?-1:1)))});showServers('List refreshed.')}
function requestJoin(i){
 if(joining||host===i||servers[i][1]>=servers[i][2]||fromScreen==='pause'&&reason())return
 confirmBox('Join '+servers[i][0]+'?',characters[selected].name+' · '+characters[selected].camp+' · Preview only','Join',()=>join(i))
}
function join(i){
 if(joining||host===i||fromScreen==='pause'&&reason())return
 joining=true
 page('joining',`<article class="modal"><small>Switching server</small><h2>Joining ${servers[i][0]}…</h2><p>${characters[selected].name}</p></article>`)
 foot.innerHTML=''
 setTimeout(()=>{
  joining=false
  if(fail||servers[i][1]>=servers[i][2]){fail=false;showServers('Transfer failed. Still on '+servers[host][0]+'.',i);return}
  servers[host][1]--;host=i;servers[host][1]++
  fromScreen==='pause'?enter():slots()
 },950)
}
function back(){
 if(roll||joining)return
 if(modal.open){modal.close();return}
 if(screenId==='creator'){
  if(characters[selected])return step===6?go(1):step===1?go(3):leave()
  return step?go(step-1):leave()
 }
 if(screenId==='servers')return fromScreen==='pause'?pauseMenu():slots()
 if(screenId==='world')return pauseMenu()
 if(screenId==='pause')return world()
 if(screenId==='slots')menu()
}
onkeydown=e=>{
 if(modal.open||roll||joining||e.target.matches('input,select,textarea')&&e.key!=='Escape')return
 if(e.key==='Escape'){e.preventDefault();back();return}
 const k=e.key.toLowerCase()
 if(edit&&(k==='q'||k==='e'))yaw+=k==='q'?-.35:.35
 if(screenId==='slots'&&['a','d','arrowright','arrowleft'].includes(k)){
 e.preventDefault();let delta=k==='a'||k==='arrowleft'?-1:1
 let cards=[...document.querySelectorAll('.card')]
 for(let j=1;j<=4;j++){let i=(selected+delta*j+4)%4;if(!cards[i].disabled){selected=i;slots();break}}
 }
}
setInterval(guard,300)
menu();requestAnimationFrame(loop)
