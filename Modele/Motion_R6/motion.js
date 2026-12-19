// Ruch w lokalnych osiach R6. Czas w sekundach, kierunek marszu −Z.
globalThis.Motion=(()=>{
const {sin,cos,PI,abs,max,min}=Math,T=2*PI
const clipNames=['Idle','Walk','Run','Jump']
const smooth=x=>{x=min(1,max(0,x));return x*x*(3-2*x)}
const pulse=(t,a,b,c,d)=>smooth((t-a)/(b-a))*(1-smooth((t-c)/(d-c)))
const flick=(t,a,w)=>pulse(t,a,a+w*.21,a+w*.32,a+w)-.22*pulse(t,a+w*.57,a+w*.9,a+w,a+1.4*w)
const original=Rig.build
// Podział po połączonych wyspach siatki, również przy szwach koloru.
function islands(n){
 const a=n.a,f=n.f,links=new Map(),sets=[],root=x=>sets[x]===x?x:(sets[x]=root(sets[x]))
 for(let i=0;i<a.length/6;i++){
  const key=a.slice(i*6,i*6+3).map(v=>Math.round(v*1000)).join('/')
  if(!links.has(key))links.set(key,i)
  sets.push(links.get(key))
 }
 for(let i=0;i<f.length;i+=3)for(let k=1;k<3;k++)sets[root(f[i+k])]=root(f[i])
 const data=new Map()
 for(let i=0;i<f.length;i+=3){
  let k=root(f[i])
  if(!data.has(k))data.set(k,{low:[99,99,99],high:[-99,-99,-99],ids:[]})
  let o=data.get(k);o.ids.push(i)
  for(let j=0;j<3;j++)for(let r=0;r<3;r++){
   let x=a[f[i+j]*6+r]+n.p[r];o.low[r]=Math.min(o.low[r],x);o.high[r]=Math.max(o.high[r],x)
  }
 }
 return [...data.values()]
}
function extract(n,ids,name,p){
 const a=[],f=[],map=new Map()
 for(const i of ids)for(let k=0;k<3;k++){
  const id=n.f[i+k]
  if(!map.has(id)){
   map.set(id,a.length/6)
   for(let j=0;j<6;j++)a.push(n.a[id*6+j]+(j<3?n.p[j]-p[j]:0))
  }
  f.push(map.get(id))
 }
 return {name,p,a,f,parent:n.parent}
}
function rebuild(n){
 const legs=n.name==='Legs',antenna=/_Hat_.*[Cc]zul/.test(n.name)
 if(!legs&&!antenna)return [n]
 const groups=[[],[],[]]
 for(const o of islands(n)){
  const moving=legs||o.high[1]>2.64&&(o.low[0]>.05||o.high[0]<-.05)
  const side=moving?Math.sign(o.low[0]+o.high[0]):0
  groups[side+1].push(...o.ids)
 }
 return groups.flatMap((ids,k)=>{
  if(!ids.length)return []
  let s=k-1
  let p=legs?[s*.508,-1,0]:!s?n.p:n.name.startsWith('06')?[s*.41,2.14,-.16]:[s*.29,2.2,-.34]
  return [extract(n,ids,(legs?'Leg':n.name)+(s<0?'_L':s>0?'_R':'_Mount'),p)]
 })
}
// Ciężkie sylwetki stawiają dłuższy krok. Czas pełnego cyklu podajemy w klatkach.
const timing={Human:[26,17],Lupine:[24,15],Feline:[23,14],Ursine:[31,20],Reptilian:[28,18],Avian:[25,16],Deepborn:[29,18],Tideborn:[27,17],Beetle:[30,19],Mantis:[24,15],Spider:[25,16],Moth:[27,17],Mycelian:[30,19],Florakin:[26,16],Crystalkin:[29,18],Stoneheart:[32,21]}
function duration(line,clip){return [12,...timing[line].map(x=>x/24),1.25][clipNames.indexOf(clip)]}
function body(line,clip,seconds){
 const d=duration(line,clip),t=Math.max(0,Math.min(seconds,d)),u=t/d
 const idle=clip==='Idle',jump=clip==='Jump',run=clip==='Run',gait=run||clip==='Walk'
 const heavy=['Ursine','Stoneheart','Beetle'].includes(line),nimble=['Feline','Lupine','Mantis'].includes(line)
 const phase=u*T,pace=run?1:gait?.45:0
 const prep=jump?pulse(t,0,.146,.16,.3):0,air=jump?pulse(t,.16,.34,.73,.975):0
 const impact=jump?pulse(t,.85,.987,1.01,1.245):0
 const arc=jump?max(0,1-((t-.58)/.365)**2):0
 const compress=prep+impact*(heavy?1.2:.88)
 const id=Object.keys(timing).indexOf(line),a=1.14+(id*1.17)%3.4
 const listen=idle?pulse(t,a,a+.26,a+.81,a+1.37):0
 const glance=idle?pulse(t,7.36,7.78,8.35,8.94):0
 const look={Human:[.21,-.19],Deepborn:[-.29,.16],Lupine:[.33,-.08],Feline:[-.24,.34],Ursine:[.14,0],Reptilian:[.23,-.27],Avian:[-.38,.28],Beetle:[-.14,.03],Mantis:[.19,-.29],Spider:[.25,.12],Moth:[-.12,.13],Mycelian:[.11,-.16],Florakin:[-.16,.21],Tideborn:[-.23,.16],Crystalkin:[.09,0],Stoneheart:[0,-.12]}[line]
 const turn=listen*look[0]+glance*look[1]
 const blink=idle?max(...[a-.09,5.77,8.65,8.94,10.82].map(v=>pulse(t,v,v+.057,v+.083,v+.164))):0
 const legs=[]
 for(let s of [-1,1]){
  const f=(u+(s<0?.5:0))%1,stance=run?.33:.55
  const support=f<stance,slide=support?f/stance:(f-stance)/(1-stance)
  const amp=(run?.87:.42)*(heavy?.93:nimble?1.08:1)
  const angle=gait?amp*(support?1-2*slide:2*smooth(slide)-1):jump?air*(s>0?.95:-.56)+compress*(s>0?.41:-.43):0
  let lift=gait&&!support?(run?.24:.155)*sin(PI*slide)**2:jump&&s>0?.19*air:0
  const depth=max(2*cos(angle)+abs(sin(angle))*(angle>0?.517:.603),1.995*cos(angle)+abs(sin(angle))*(angle>0?.521:.629))
  legs.push({angle,depth,lift,support})
 }
 // Ustaw biodro względem podeszwy, aby noga podporowa nie przenikała przez podłoże.
 const grounded=gait&&legs.some(l=>l.support)
 const baseY=max(...legs.filter(l=>!grounded||l.support).map(l=>l.depth-l.lift))-2
 if(grounded)for(const l of legs)if(!l.support)l.lift=max(l.lift,l.depth-baseY-2)
 const flight=run&&u%.5>.33?.14*sin(PI*(u%.5-.33)/.17)**2:0
 const rise=baseY+flight+arc*(heavy?1.47:1.9)
 const style=(timing[line][0]-26)*.009
 const lean=-(pace*((heavy?.2:nimble?.34:.27)-style)+compress*(.41+style)+air*(.135+style))
 const yaw=gait?.13*pace*cos(phase-.24):.19*turn
 const sway=gait?.036*sin(phase):0
 return {idle,gait,run,jump,prep,impact,air,compress,heavy,nimble,turn,blink,rise,lean,yaw,sway,legs,pace,t,u,phase,listen,glance,arc}
}
function sample(name,line,b){
 const {idle,gait,run,jump,prep,impact,air,compress,heavy,nimble,turn,blink,rise,lean,yaw,sway,legs,pace,t,u,phase,listen,glance}=b
 const s=/_L$|Ear-1|Gill-1|Leaf-1/.test(name)?-1:1
 const leg=legs[s<0?0:1],left=s<0
 if(name==='Torso')return [lean,yaw,sway*.48,0,rise,0]
 if(name==='Head'){
  const check=idle&&line==='Human'?pulse(t,5.14,5.65,6.61,7.26):0
  return [-lean*.69-.064*glance+.06*impact-.24*check,turn-yaw*.8+.29*check,-sway*.46+((nimble||line==='Avian')?.071*listen:0)]
 }
 if(name.startsWith('Leg_'))return [leg.angle,0,0,0,rise+leg.lift,0]
 if(name==='Eyes')return [0,0,0,0,0,0,1,1-.94*blink,1]
 if(name.startsWith('Arm_')){
  const swing=gait?-leg.angle*(run?1.04:.75)-lean*.36:0
  const check=idle&&line==='Human'&&left?pulse(t,5.25,5.8,6.53,7.15):0
  const balance=jump?(-.55*prep+(left?1.19:-.64)*air+.58*impact):0
  return [swing+balance+.43*check,0,s*(.045+.085*pace+.56*air+.23*impact)]
 }
 if(/^Ear/.test(name)){
  const snap=idle?flick(t,left?1.18:1.47,.34)+flick(t,left?9.35:6.62,.24):0
  const focus=idle?pulse(t,left?3.5:3.72,4.04,4.5,4.93):0
  return [-.27*pace-.23*impact+.2*snap,s*.24*focus,-s*.34*snap]
 }
 if(name.startsWith('Tail_')){
  if(line==='Ursine')return []
  const j=+name.split('_')[1],cat=line==='Feline',l=t-j*(cat?.083:.05)
  let sweep=idle?pulse(l,1.3,2.34,2.68,3.8)-.64*pulse(l,3,4,4.41,5.75):0
  let tip=idle&&cat&&j>=5?flick(l,7,.55)-.68*flick(l,7.77,.57):0
  return [(-.09*air+.071*impact+(gait?.042*pace*sin(phase*2-j*.4):-.049*sweep)),(cat?.133:.092)*sweep+.22*tip+(gait?.06*sin(phase-j*.37)*pace:0),cat?.094+.013*j:0]
 }
 if(/_Hat_.*[Cc]zul.*_[LR]$/.test(name)){
  const search=idle?pulse(t,left?1.23:1.81,left?1.58:2.28,2.7,3.52)+.47*flick(t,left?7.2:9.1,.54):0
  const amp=line==='Moth'?.085:.19
  return [amp*search+.13*pace+.11*air-.13*impact,s*.12*search,s*(amp*search+.035*pace)]
 }
 if(/Skrzydla/.test(name)){
  const moth=line==='Moth',delay=left?0:.055
  const settle=idle?(moth?flick(t-delay,2.26,.49)+.62*flick(t-delay,2.81,.38):pulse(t-delay,5.16,5.69,5.94,6.65)):0
  const beat=jump?pulse(t,.18,.32,.38,.535)-.78*pulse(t,.43,.56,.63,.77)+.58*pulse(t,.72,.82,.87,1.03):0
  return [.095*settle+.19*beat,s*(-.34*pace+.32*beat+.16*settle),s*(.22*settle+.48*beat-.11*pace-.095*impact)]
 }
 if(/_Pokrywy/.test(name))return [0,s*.16*air,s*.085*air]
 if(/_Lotki|_Platki/.test(name))return [.12*air,s*(.16*air-.16*pace),s*(.19*air-.063*impact)]
 if(/_Sierpy/.test(name))return [0,s*.22*air,s*(.14*air+.14*prep)]
 if(/_Dodatkowe_ramiona/.test(name)){
  const reach=idle?pulse(t,left?3.8:8,left?4.1:8.42,left?4.51:8.66,left?5:9.1):0
  return [-.14*reach,s*.19*reach,s*(.21*reach+.28*air+.12*impact)]
 }
 if(/_Sterowki/.test(name))return [-.19*pace-.32*air+.2*impact,0,0]
 if(/_Ogon/.test(name))return [.066*pace,.083*(idle?pulse(t,3,4,4.6,6):gait?sin(phase):air),0]
 if(/_Jezyk/.test(name)){const out=idle?flick(t,4.1,.24)+flick(t,4.39,.21):0;return [.095*out,0,0,0,0,-.045*out]}
 if(/^Gill/.test(name)&&line==='Tideborn'){
  const flare=idle?pulse(t,3.14,3.41,3.53,4.15)+.48*pulse(t,8.92,9.23,9.36,10.1):0
  return [0,s*(.19*flare-.16*pace),s*.13*flare]
 }
 if(/^Leaf/.test(name)||/^Bell/.test(name)){
  const j=Number(name.at(-1)),bend=gait?.085*pace*sin(phase*2-.55*j):0
  return [.14*pace+.19*air-.18*impact+bend,0,s*bend*.6]
 }
 return []
}
function build(race,line,i,opt={}){
 const nodes=original(race,line,i,opt).flatMap(rebuild)
 const rig={race,line,i,clip:'Idle',last:-1}
 for(let n of nodes){
  n.motion=null;n.rig=rig
  if(n.name==='Torso'){n.p[1]=-1;for(let j=1;j<n.a.length;j+=6)n.a[j]+=.2}
 }
 nodes.rig=rig
 return nodes
}
function play(nodes,clip){
 if(!clipNames.includes(clip))throw Error(clip)
 nodes.rig.clip=clip;nodes.rig.last=-1
}
function pose(n,t){
 const r=n.rig
 if(r.last!==t){r.frame=body(r.line,r.clip,t);r.last=t}
 const [x=0,y=0,z=0,u=0,v=0,w=0,a=1,b=1,c=1]=sample(n.name,r.line,r.frame)
 const X=sin(x/2),Y=sin(y/2),Z=sin(z/2),A=cos(x/2),B=cos(y/2),D=cos(z/2)
 return {translation:[u,v,w].map((e,i)=>e+n.p[i]-(n.parent?.p[i]||0)),rotation:[X*B*D+A*Y*Z,A*Y*D-X*B*Z,A*B*Z+X*Y*D,A*B*D-X*Y*Z],scale:[a,b,c]}
}
Rig.pose=pose
return {build,play,pose,duration,clipNames}
})()