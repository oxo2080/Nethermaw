const burdens=[["Brittle Bones","+30% damage from falls and blunt weapons.","+8% movement speed."],["Short Breath","-20% max stamina.","+10% M1 damage."],["Abyssal Blood","Curse Strain builds 25% faster.","+15% luck: rare loot more often."],["Ravenous","Hunger drops 50% faster.","+10% max HP."],["Clouded Eyes","Shorter sight range.","Nearby enemy footsteps show as markers."],["Misfortune","-15% luck.","+15% XP."],["Hot Blood","+50% fire damage.","Immune to Chill."],["Heavy Hand","-10% attack speed.","+15% posture damage."],["Glass Jaw","-15% max HP.","+10% movement speed."],["Lone Wolf","-15% damage with an ally nearby.","+15% damage when fighting alone."],["Fragile Mind","Curse hallucinations start at stage 2.","Incantation mastery grows 25% faster."],["Branded","The Guild pays 20% less for relics.","+10% max Essence."]]
const $=q=>document.querySelector(q),main=$('main'),foot=$('footer'),db=LIB.races
const repeat=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('')
$('#ash').innerHTML=repeat(35,i=>`<i style="left:${i*31%97}%;top:${i*17%116}%;width:2px;height:2px;animation-delay:-${i*.47}s"></i>`)
let race='Insectoid',line='Moth',index=1,tab=0,edit=false,roll=null,reduce=matchMedia('(prefers-reduced-motion: reduce)').matches,zoom=false,yaw=.28,drag=null,saved=null
let opt={hair:0,tint:0,eyes:0,coat:0,skin:0,brow:0,mark:0,alternate:0,noHat:0,collar:0}
const tiers=['Common','Uncommon','Rare','Legendary','Concept','Concept'],tones=['#e6d7b6','#8addc8','#ccafff','#ffca72','#a5dbea','#a5dbea']
const render=Portrait(660,660),cache=new Map(),paint=new ImageData(660,660)
let last=0,still=''
function field(key,label,list,current,locked=false){
 return `<label>${label}<select data-key="${key}" ${locked?'disabled':''}>${list.map((s,i)=>`<option value="${i}" ${i===current?'selected':''}>${s}</option>`).join('')}</select></label>`
}
function show(i){
 let v=db[race].variants[i]
 document.body.style.setProperty('--tone',tones[i])
 $('#name').textContent=v.name;$('#tier').textContent=tiers[i]+(v.weight?' · '+v.weight+'%':' · Preview')
 $('#passive').textContent=v.effect
 $('#model').href='../Living_R6/GLB/'+[race,line,v.key].join('_')+'.glb'
 $('#track').innerHTML=repeat(5,k=>`<span style="left:${28+(k-2)*44}%">${db[race].variants[k===2?i:(i+k+2)%4].name}</span>`)
}
function model(i){
 if(!cache.has(i))cache.set(i,Rig.build(race,line,i,opt))
 return cache.get(i)
}
function spin(){
 if(roll||step!==1)return
 const to=Spin.pick(Math.random()*100)
 if(reduce){index=to;settle();return}
 for(let i=0;i<4;i++)model(i)
 zoom=false;drag=null
 roll={from:index%4,to,start:performance.now(),prev:-1}
 document.querySelectorAll('button,select').forEach(b=>b.disabled=true)
 $('#spin').textContent='Rolling…';$('#model').style.visibility='hidden'
}
function frameNow(now){
 let i=index,angle=yaw,flash=1
 if(roll){
  let t=(now-roll.start)/1000,s=Spin.sample(t,roll.from,roll.to)
  if(t>3.32){index=roll.to;roll=null;yaw=.28;settle();return}
  i=s.idx;angle=s.angle;flash=s.flash
  if(i!==roll.prev){show(i);roll.prev=i}
  for(let el of $('#track').children)el.style.transform='translateX('+(-100*s.offset)+'%)'
  $('#spin').style.background='linear-gradient(90deg,#23504e '+s.progress*100+'%,#13121d 0)'
 }
 let span=zoom?3.9:['Moth','Mantis','Avian','Reptilian','Beetle','Spider'].includes(line)?9.55:7.45
 paint.data.set(render(model(i),reduce?0:now/1000,angle,span,zoom?1.57:line==='Beetle'?.7:.26,flash))
 $('#figure').getContext('2d').putImageData(paint,0,0)
}
function loop(t){if(edit&&!document.hidden&&t-last>=32&&(!reduce||still!==yaw+'_'+zoom)){frameNow(t);last=t;still=yaw+'_'+zoom}requestAnimationFrame(loop)}
