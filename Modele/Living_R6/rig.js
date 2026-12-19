// Układ R6 w studach. Środek tułowia w początku układu, przód w kierunku −Z.
globalThis.Rig=(()=>{
const {sin,cos,PI}=Math,TAU=2*PI
const rgb=c=>typeof c==='string'?c.match(/../g).map(x=>parseInt(x,16)):c
const mix=(a,b,t)=>rgb(a).map((v,i)=>v*(1-t)+rgb(b)[i]*t)
const suits=['233842','3f2938','343744','3a4233','54332b','191b26'],hairColors=['392633','834a38','ded4c2','282936','a0895a','48546e'],eyes=['71e7d4','ffb973','c9b2ff','a8cff5','bfda68','fd6675']
const setMap={Avian:[3,5],Reptilian:[1,1],Moth:[6,6],Beetle:[4,8],Spider:[7,7],Mantis:[2,9]}
function build(race,line,i,opt={}){
 const variant=LIB.races[race].variants[i],K=variant.key,C=variant.color,alt=mix(C,'fff2da',.56),dark=mix(C,'120c1c',.48),set=setMap[line]?.[i===2||i===3?1:0]
 const nodes=[],sides=[-1,1],ink='1b1721',belt='593832',gold='c69b58',coat=suits[opt.coat||0],fur=hairColors[opt.tint||0],pale='eee3cf'
 const skin=({Wayfarer:'b0805c',Paleface:'d6d6de',SaltVeined:'b0bac4'})[K]||({Deepborn:'939dad',Tideborn:'73a2a3',Mycelian:'bfb29a',Florakin:'8fab6c',Crystalkin:C})[race]||['b67f5c','825344','e0b389','633c35'][opt.skin||0]
 const iris=({Albino:'ce2935',Shadowpelt:'ffd250',Lanterneye:'ffe696',Iridescent:'78dce6'})[K]||eyes[opt.eyes||0]
 // Węzeł zawiera nieruchomy punkt mocowania oraz funkcję ruchu w cyklu 6 s.
 function part(name,p=[0,0,0],motion=null,parent=null){
  const n={name,p,motion,parent,a:[],f:[]};nodes.push(n);return n
 }
 function put(n,x,y,z,c){n.a.push(x-n.p[0],y-n.p[1],z-n.p[2],...rgb(c).map(v=>Math.max(0,Math.min(255,Math.round(v)))))}
 function shape(n,x,y,z,w,h,d,c,rz=0,taper=1,N=4,rx=0){
  let base=n.a.length/6
  for(let l=0;l<2;l++)for(let k=0;k<N;k++){
   let a=(k+.5)*TAU/N,scale=(l?taper:1)*(N===4?.70710678:.5),X=w*cos(a)*scale,Y=h*(l-.5),Z=d*sin(a)*scale,B=Y*cos(rx)-Z*sin(rx)
   put(n,x+X*cos(rz)-B*sin(rz),y+X*sin(rz)+B*cos(rz),z+Y*sin(rx)+Z*cos(rx),c)
  }
  for(let k=0;k<N;k++){
   let a=base+k,b=base+(k+1)%N
   n.f.push(a,a+N,b,b,a+N,b+N)
   if(k>0&&k<N-1)n.f.push(base,a,b,base+N,b+N,a+N)
  }
 }
 function gem(n,x,y,z,r,c,a=0){shape(n,x,y+r*.42,z,r,r*.9,r,c,a,.08,5);shape(n,x,y-r*.27,z,r*.13,r*.57,r*.13,c,a,7.65,5)}
 function mesh(n,key,tint,sign=0){
  const {a,f}=LIB.lib[key],indices=new Map(),hair=key.startsWith('Hair_')
  for(let k=0;k<f.length;k+=3){
   if(sign&&(a[6*f[k]]+a[6*f[k+1]]+a[6*f[k+2]]<0?-1:1)!==sign)continue
   for(let j=k;j<k+3;j++){
    let id=f[j],o=6*id
    if(!indices.has(id)){
     indices.set(id,n.a.length/6)
     let [x,y,z,r,g,b]=a.slice(o,o+6),l=(r+g+b)/3
     let col=hair?rgb(tint).map(v=>v*l/215):mix([r,g,b],rgb(tint).map(v=>v*(.33+l/155)),.52)
     if(!hair&&K==='Striped'&&Math.sin(10*x+6*y)>.52)col=mix(col,ink,.55)
     if(!hair&&K==='Ashwing'&&sin(8*y+3*x)>0)col=mix(col,'d7d1c9',.48)
     if(!hair&&K==='Lacquerwing'&&Math.abs(x)>1.3)col=mix(col,'e93242',.53)
     put(n,x,y+(hair?1.5:0),z,col)
    }
    n.f.push(indices.get(id))
   }
  }
 }
 const torso=part('Torso',[0,-.8,0],t=>[.012*sin(2*t),.021*sin(t),0,0,.033*sin(2*t),0])
 const head=part('Head',[0,1,0],t=>[.024*sin(t*2+.6),.095*sin(t),.02*cos(t)],torso)
 const legs=part('Legs')
 const lids=part('Eyes',[0,1.45,-.62],t=>[0,0,0,0,0,0,1,1-.94*Math.pow(Math.max(0,cos(2*t-.44)),190),1],head)
 shape(torso,0,0,0,2,2,1,coat)
 if(race!=='Crystalkin')shape(head,0,1.5,0,1.24,1.1,1.22,skin)
 else {shape(head,0,1.56,0,1.18,1.14,1.25,C,0,1.24,8);shape(head,0,1.31,-.58,.26,.56,.25,dark,0,2,5)}
 if(race!=='Crystalkin'&&opt.hair!==12)mesh(head,'Hair_'+LIB.styles[opt.hair||0],fur)
 shape(torso,0,-.73,0,2.1,.24,1.11,belt)
 shape(torso,0,-.73,-.6,.33,.32,.11,gold)
 shape(torso,0,-.73,-.68,.22,.21,.08,ink)
 shape(torso,-.16,.09,-.537,.18,2.22,.075,belt,-.75)
 shape(torso,-.73,-.85,-.63,.49,.5,.31,belt)
 shape(torso,-.73,-.8,-.81,.53,.2,.08,'845242')
 shape(torso,-.73,-.8,-.87,.08,.08,.04,gold)
 if(!set||opt.collar===1){
  shape(torso,0,.91,0,2.13,.34,1.26,dark)
  shape(torso,0,.84,-.64,1.97,.2,.13,C,.12)
  shape(torso,.53,.87,-.76,.31,.31,.1,gold,.785)
  shape(torso,.53,.87,-.83,.21,.21,.09,alt,.785)
 }
 const scarf=part('Sash',[-.74,-.7,-.51],t=>[.09*sin(2*t),.1*sin(t),.12*sin(2*t+.45)],torso)
 shape(scarf,-.79,-1.23,-.55,.29,1.04,.07,dark,-.1)
 shape(scarf,-.84,-1.62,-.6,.3,.06,.05,gold,-.1)
 for(const s of sides){
  const arm=part(s<0?'Arm_L':'Arm_R',[1.51*s,.83,0],t=>[s*.04*sin(t+.4),0,s*(.033+.018*cos(2*t))],torso)
  const x=s*1.51
  shape(arm,x,.19,0,.98,1.65,1,coat)
  shape(arm,x,-.78,0,.91,.46,.91,skin)
  for(let j=0;j<3;j++){
   shape(arm,x,.49+j*.18,0,1.11-j*.045,.23,1.09,j===1?belt:ink,s*.09)
   shape(arm,x,.45+j*.18,-.56,1.06-j*.04,.038,.045,gold,s*.09)
  }
  shape(arm,x,-.32,0,1.01,.57,1.02,belt)
  for(let j=0;j<3;j++)shape(arm,x,-.16-j*.17,-.53,.91,.088,.08,j===0?gold:ink,s*.07)
  shape(legs,s*.508,-2,0,.99,2,1,ink)
  shape(legs,s*.508,-2.53,-.043,1,.94,1.12,belt)
  shape(legs,s*.508,-2.88,-.054,1.01,.23,1.15,ink)
  for(let j=0;j<2;j++)shape(legs,s*.508,-2.05+j*.19,0,1.01,.105,1.03,j?belt:gold)
  let eye=K==='AbyssTouched'&&s>0?'9a52ea':iris
  if(K==='EchoEye')shape(lids,.253*s,1.45,-.646,.36,.25,.055,C,0,1,8)
  shape(lids,s*.253,1.45,-.681,.302,.154,.034,K==='WetEye'?'090811':ink)
  shape(lids,s*.224,1.45,-.708,K==='WetEye'?.055:.105,.116,.033,eye)
  shape(lids,s*.212,1.479,-.73,.036,.035,.012,pale)
  shape(head,s*.25,1.59,-.674,.37,.056,.055,race==='Crystalkin'?dark:fur,s*(opt.brow===1?-.13:.17))
  if(opt.mark===1||K==='Wayfarer')shape(head,.36*s,1.29,-.623,.21,.05,.024,'974b45',s*.36)
  if(opt.mark===2||K==='SaltVeined'||K==='AbyssTouched')for(let j=0;j<3;j++)shape(head,s*(.38+j*.046),1.31-j*.1,-.632,.035,.15,.034,K==='SaltVeined'?pale:C,(-1)**j*.51)
  if(opt.mark===3)for(let j=0;j<3;j++)shape(head,s*(.29+j*.082),1.26+j%2*.04,-.633,.04,.04,.035,belt)
  if(K==='CoalScribe')for(let j=0;j<4;j++)shape(arm,x+.13*sin(j*2),-.71-j*.071,-.468,.26,.043,.028,ink,s*(j%2?.64:-.53))
  if(K==='Thornwake'&&s===1)for(let j=0;j<7;j++){
   shape(arm,x,-.62+j*.17,0,1.075,.067,1.12,dark,.19)
   gem(arm,x+.52,-.54+j*.17,-.28,.19,C,-1)
  }
 }
 shape(head,0,1.13,-.633,.196,.034,.032,ink)
 if(K==='AlchemistBlood'||K==='Bellmarked'){
  let bell=K==='Bellmarked',n=part('Talisman',[.62,1.42,-.19],t=>[.11*sin(t*3),0,.19*sin(t*2)],head)
  if(bell){shape(n,.676,1.27,-.19,.25,.28,.25,gold,0,.41,7);shape(n,.68,1.24,-.322,.024,.15,.02,ink,.32);gem(n,.68,1.1,-.19,.09,gold)}
  else{shape(head,.33,1.27,-.632,.15,.15,.02,C,.785);shape(head,.33,1.27,-.65,.083,.083,.02,skin,.785);gem(n,.66,1.28,-.19,.13,C)}
 }
 if(K==='Inkvein')for(let j=0;j<6;j++)shape(head,-.54+j*.06,1.06+j*.055,-.644,.039,.127,.03,ink,j%2?-1.35:-.2)
 if(set){
  for(const key of Object.keys(LIB.lib).filter(n=>n.startsWith('0'+set+'_'))){
   const back=key.includes('BodyBack'),hat=key.includes('Hat'),tail=key.includes('Waist'),face=key.includes('Face')
   if(/Sierpy|Zuwaczki/.test(key)!==!!opt.alternate&&/Sierpy|Zuwaczki|Wasy|Lotki|Platki/.test(key))continue
   if(hat&&opt.noHat||key.includes('Neck')&&opt.collar)continue
   for(const s of back? sides:[0]){
    const p=back?[s*.39,.56,.63]:hat?[0,2.01,0]:tail?[0,-.96,.5]:face?[0,1.18,-.56]:[0,.91,0]
    const n=part(key+(s?s<0?'_L':'_R':''),p,t=>back?
     [.045*cos(2*t),s*(.12+(.12+.026*i)*sin((line==='Moth'?4:2)*t+.14*s)),s*.052*cos(2*t+.28*s)]:
     tail?[.051*cos(2*t),.17*sin(2*t+.35),.043*cos(t)]:hat?[.049*cos(3*t),.027*sin(2*t),.041*sin(t)]:
     face?[.16*sin(6*t),.055*cos(4*t),0]:[.015*cos(t*2),0,0],hat||face?head:torso)
    mesh(n,key,C,s)
    if(back&&K==='Spined')for(let j=0;j<5;j++)gem(n,s*(1.12+j*.23),.85-j*.32,.94,.46,C,-s*.85)
   }
  }
 }
 if(['Lupine','Feline','Ursine'].includes(line)){
  for(const s of sides){
   let n=part('Ear'+s,[s*.54,1.83,0],t=>[.054*sin(t*3),0,s*(.045*sin(t*2)+.18*Math.pow(Math.max(0,cos(2*t+s)),22))],head)
   const bear=line==='Ursine',cat=line==='Feline'
   shape(n,s*.621,2.19,0,bear?.61:.56,bear?.53:cat?.72:.94,.39,C,-s*.24,bear?.71:.13,6)
   shape(n,s*.63,2.16,-.19,.28,bear?.22:.49,.1,dark,-s*.24,.09)
   if(K==='Frostmane')gem(n,s*.69,2.47,0,.24,'dcffff',-s*.24)
  }
  let parent=torso,p=[0,-.8,.49]
  for(let j=0;j<(line==='Ursine'?2:8);j++){
   let x=p[0],y=p[1],z=p[2],th=line==='Feline'?.23:line==='Ursine'?.54:.49+.14*sin(j*.48)
   let n=part('Tail_'+j,p,t=>[.043*sin(2*t-j*.38),.081*sin(2*t-.32*j),.051*sin(2*t-.25*j)],parent)
   let c=K==='Cinderstripe'&&j%2?'ff9e43':K==='Striped'&&j%2?dark:j>5?alt:C
   let dy=j<3?-.23:j<5?-.07:.19
   shape(n,x+.135,y+dy/2,z+.134,th+.115,th+.062,.62,c,0,1,6)
   shape(n,x,y,z,th+.07,th+.06,th+.07,c,0,1,6)
   p=[x+.265,y+dy,z+.244];parent=n
  }
 }
 if(race==='Deepborn'||race==='Tideborn'){
  for(const s of sides){
   let n=part('Gill'+s,[.55*s,1.38,0],t=>[.09*sin(2*t),s*.17*cos(3*t),s*.06*sin(t)],head)
   let count=race==='Deepborn'?3:6
   for(let j=0;j<count;j++){
    shape(n,s*(.71+.075*j),1.25+.072*j,.09+j*.044,.16,.49+.061*j,.15,j%2?alt:C,-s*(.73+j*.13),.04)
    if(K==='Pearlscale'||K==='Glassfin'||K==='Brinecrest')gem(n,s*(.83+j*.11),1.36+j*.1,.01,.105,pale)
   }
   if(K==='Brinecrest')for(let j=0;j<3;j++)gem(n,s*(.41+j*.13),2.21+j*.082,0,.34,alt,-s*.36)
   if(K==='Lanterneye')gem(n,s*.76,1.09,-.22,.19,C)
  }
 }
 if(race==='Mycelian'){
  const n=part('Canopy',[0,2.03,0],t=>[.032*cos(2*t),0,.05*sin(2*t)],head)
  shape(n,0,2.25,0,2.64,.27,2.48,alt,0,.81,12)
  shape(n,0,2.6,0,2.52,.62,2.44,C,0,.32,12)
  for(let j=0;j<12;j++){
   let a=j*TAU/12,x=sin(a),z=cos(a)
   shape(n,x*.85,2.63,z*.85,.29,.12,.27,alt,0,1,6)
   if(K==='Foxfire'||K==='Glowcap')shape(n,x*1.1,2.13,z*1.1,.112,.12,.105,'8efffa')
   if(K==='Sporebell'){
    let bell=part('Bell'+j,[x*1.19,2.13,z*1.19],t=>[.16*cos(3*t+a),0,.2*sin(t*3+a)],n)
    shape(bell,x*1.19,1.96,z*1.19,.046,.34,.046,gold)
    shape(bell,x*1.19,1.76,z*1.19,.24,.24,.24,C,0,.4,6)
   }
   if(K==='Capcrown'&&j%2===0)gem(n,x*.55,2.89,z*.55,.36,gold)
   if(K==='Moldling'&&j%2===0)shape(n,x,2.59,z,.36,.19,.33,dark,0,.35,6)
  }
  if(K==='VioletCore')gem(n,0,2.42,-1.23,.43,'ce8cff')
 }
 if(race==='Florakin'){
  for(const s of sides)for(let j=0;j<4;j++){
   let n=part('Leaf'+s+'_'+j,[s*.51,1.9,0],t=>[.11*sin(t*2+j),s*.1*cos(2*t),s*.13*sin(t*2-j*.54)],head)
   let x=s*(.55+j*.12),y=2.38-j*.16
   shape(n,x,y,.07,.39,1.08,.19,j%2?C:dark,-s*(.38+j*.28),.055,5)
   if(['Bloomed','Winterbud','Nightbloom'].includes(K)){
    gem(n,x,y+.21,-.16,K==='Winterbud'?.21:.35,K==='Winterbud'?pale:alt)
    if(K==='Bloomed')gem(n,x,y+.21,-.34,.12,gold)
   }
   if(K==='Mossback')shape(torso,x,.7-j*.25,.62,.75,.86,.54,C,s*.47,.55,6)
  }
 }
 if(race==='Crystalkin'||race==='Stoneheart'){
  const crystal=race==='Crystalkin'
  for(let j=0;j<7;j++){
   let x=(j-3)*.21
   const n=part('Shard'+j,[x,crystal?1.99:.17,0],t=>[.031*cos(2*t+j),.11*sin(t+j),.034*sin(t*3+j),0,.043*sin(2*t+j),0],crystal?head:torso)
   gem(n,x,crystal?2.16+.13*cos(j*2):.28+.18*cos(j*2),crystal?0:-.58,crystal?.55:.31,K==='Prismatic'?eyes[j%6]:j%2?dark:C,-x*.67)
  }
  if(!crystal){
   let n=part('Heartstone',[0,.12,-.79],t=>{let b=1+.13*Math.pow(Math.max(0,cos(6*t)),4);return [0,0,0,0,0,0,b,b,b]},torso)
   gem(n,0,.12,-.79,.65,C)
  }
  if(['Faultline','Veined','Smokeglass'].includes(K))for(let j=0;j<7;j++)shape(crystal?head:torso,.082*sin(2*j),crystal?1.99-j*.14:.5-j*.13,crystal?-.82:-1.12,.048,.22,.034,K==='Faultline'?'ffd65e':'c57651',j%2?.62:-.62)
 }
 return nodes.filter(n=>n.a.length)
}
// Osie i kwaterniony wspólne dla eksportu i podglądu.
function pose(n,t){
 let [x=0,y=0,z=0,u=0,v=0,w=0,a=1,b=1,c=1]=n.motion?.(TAU*t/6)||[]
 let X=sin(x/2),Y=sin(y/2),Z=sin(z/2),A=cos(x/2),B=cos(y/2),D=cos(z/2)
 return {translation:[u,v,w].map((e,i)=>e+n.p[i]-(n.parent?.p[i]||0)),rotation:[X*B*D+A*Y*Z,A*Y*D-X*B*Z,A*B*Z+X*Y*D,A*B*D-X*Y*Z],scale:[a,b,c]}
}
return {build,pose,suits,hairColors,eyes}
})()