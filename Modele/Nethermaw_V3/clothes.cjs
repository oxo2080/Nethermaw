// Szablony projektu z nowymi obszyciami i trwałymi etapami zużycia.
const fs=require('fs'),path=require('path');
const src=fs.readFileSync(path.resolve(__dirname,'../../assets/clothes/clothesgen.js'),'utf8');
const lib=src.slice(0,src.indexOf('const out = __dirname')).replace('../faces/png.js','../../assets/faces/png.js');
const {OUTFITS,shirt,pants,TORSO,LIMB_R,LIMB_L,writePng,W,H,noise}=new Function('require',lib+';return {OUTFITS,shirt,pants,TORSO,LIMB_R,LIMB_L,writePng,W,H,noise}')(require);
const out=path.join(__dirname,'Clothes');fs.mkdirSync(out,{recursive:true});
const palettes=[
 ['354554','282a35','843c3b','51372e','bf9d6a'],
 ['3c5143','514333','769073','67412d','d0ac72'],
 ['9d8973','35313a','803e2c','553028','cc9162'],
 ['403255','30283f','438582','452c31','c6a066']
].map(p=>p.map(c=>c.match(/../g).map(x=>parseInt(x,16))));
const dark=[25,22,30],ivory=[223,203,162],scale=(c,k)=>c.map(x=>Math.max(0,Math.min(255,x*k)));
const preview=Buffer.alloc(1152*1152*4);
function decorate(buf,o,leg,stage){
 const gold=o.metal,leather=o.leather,accent=o.sash;
 for(const [part,map] of Object.entries(leg?{r:LIMB_R,l:LIMB_L}:{body:TORSO,r:LIMB_R,l:LIMB_L})){
 for(const [face,[ox,oy,w,h]] of Object.entries(map)){
 if(h!==128)continue;
 const front=face==='front',back=face==='back',body=part==='body';
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const i=((oy+y)*W+x+ox)*4;if(!buf[i+3])continue;
  let c=Array.from(buf.subarray(i,i+3)),d=Math.abs(x-w/2),r=noise(x*.19,y*.12);
  const band=(s,t,col)=>{s=Math.abs(s);if(s<t+2)c=s>t?dark:s>t-1.6?scale(col,1.48):scale(col,1.13-.32*s/t)};
  if(body){
   if(front||back){
    const edge=y-(front?35:26)+d*.47;
    if(edge<0)c=scale(o.robe?o.shirt:o.sash,.63+.24*r+.15*Math.sin(.48*edge));
    band(edge,2.4,gold);
    if(front){
     band(y-15+d*.35,2,o.robe?accent:leather);
     let gem=d+Math.abs(y-32)*.74;
     if(gem<11)c=gem>9?dark:gem>6?gold:scale(o.robe?accent:o.sash,x<64?1.52:.8);
     if(o.quilt)for(let y0 of [52,72,92]){if(d<14&&Math.abs(y-y0)<3)c=d>10?gold:leather}
     if(o.apron){band(Math.abs(x-64)-39,1.35,leather); if(d<26&&y>69&&y<91)c=y<75?leather:scale(leather,.65)}
     if(o.strap){const t=Math.abs(x-20-y*.69);if(y>24)band(t,6,leather);if(t<5&&y>46&&y<54)c=gold}
     if(o.robe){const t=Math.abs(x-85)+Math.abs(y-64)*.66;if(Math.abs(t-13)<1.4||Math.abs(t-7)<1)c=gold;if(t<4)c=accent}
    }
   }
   if(!o.robe){
    band(y-102,4,accent);band(y-113,8,leather);
    if(front&&d<14&&Math.abs(y-113)<9)c=(d>10||Math.abs(y-113)>5)?gold:dark;
    if(y===113&&x%16<2)c=gold;
   }
  }else if(!leg){
   if(y<20)c=scale(o.robe?o.sash:leather,1.2-y*.027);
   band(y-19,1.7,gold);
   if(y<16&&x%23===8&&y>9)c=gold;
   if(y>78&&y<114){c=scale(leather,1-.28*Math.sin((y+x*.34)*.48));band(y-82,2,gold);band(y-111,2,gold)}
   if(o.rolled)band(y-69,4,leather);
  }else{
   if(o.robe&&y<45-Math.abs(x-32)*.45){c=scale(o.shirt,.77+.28*r);band(y-40+Math.abs(x-32)*.45,1.3,gold)}
   if(o.strap&&part==='l'&&y<35&&d<25){c=scale(leather,.84+.24*r);band(y-17,2,leather);if(d<3&&y>14&&y<21)c=gold}
   if(front&&y>42&&y<78&&d+Math.abs(y-58)*.8<30){c=scale(leather,.66+.35*r);band(y-47,2,o.sash);if(d>19&&y%16<3)c=gold}
   band(y-83,3,leather);band(y-94,2,leather);
   if(front&&y>87&&y<115&&d<13&&Math.abs((y+x*.52)%9-4)<1.3)c=scale(gold,.8)
  }
  c=scale(c,.89+.18*r+.045*Math.sin(x*.52+y*.16));
  // Rozdarcia wynikają z kroju stroju. Najpierw osad i przetarcie, później prucie.
  if(stage){
   const id=o.quilt?0:o.strap?1:o.apron?2:3;
   const near=part===(id%2?'l':'r');
   const main=body?[[21,49,1],[104,68,2],[36,82,3],[74,71,0]][id]:
    leg?[near?30:47,near?57:29,id%2?1:2]:[near?45:22,o.bareArms?22:o.rolled?56:64,3-id];
   const flank=face===(part==='l'?'left':'right');
   let zones=[];
   if(front)zones=body?[main,[[108,86,0],[24,42,3],[90,93,1],[30,99,2]][id]]:
    near?[main]:[[main[0],main[1],main[2],true]];
   if(back)zones=body?[[87-id*13,56+id*8,3-id]]:near?[]:[[26,leg?69:23,1]];
   if(flank&&near)zones=[[30,leg?37:16,0,true]];
   const gr=noise(Math.floor(x/2)*.45+id,Math.floor(y/2)*.47);
   const soil=Math.max(0,(y/h-.55)*2+noise(x*.045,y*.068)-.61);
   c=scale(c,1-Math.min(.48,soil*stage*.19));
   for(const [cx,cy,type,small] of zones){
    const t=stage-(small?1:0);if(t<1)continue;
    let a=Math.floor((x-cx)/2),b=Math.floor((y-cy)/2);
    if(type===0)[a,b]=[b,-a];
    if(type===3)a=-a;
    const stain=Math.max(0,1-Math.hypot(a*.071,b*.103)+.55*(gr-.5));
    const ash=o.apron?.82:.61;
    c=scale(c,1-Math.min(.84,ash*stain*(.57+t*.33)));
    if(stain>.19&&gr>.6&&Math.abs(b+.25*a)<4&&y%3===0)c=scale(c,1.44);
    const line=type===1?Math.max(0,a-1)*.86:type===2?-.15*a:Math.min(0,a+2)*.55;
    const u=b-Math.floor(line);
    const dist=Math.abs(a)*.52+Math.abs(u)*1.25+(noise(a*.64+id,b*.58)-.5)*2.65;
    const size=t===1?1.25:t===2?3.25:5.5;
    if(dist<size+1.5&&gr>.42)c=scale(c,1.32);
    if(t<2)continue;
    if(dist<size+1)c=scale(c,u<0?.44:1.26);
    if(dist<size){
     const thread=(a===-1&&u>-2&&u<3||a===3&&u<1)&&type!==3;
     const hole=!body&&y>20&&y<80&&dist<size-1.6&&!thread;
     if(hole)buf[i+3]=0;
     c=thread?scale(o.shirt,1.21):scale(o.robe?[37,20,50]:dark,.52+.45*gr+.16*u);
    }
    if(t===3&&a>2&&a<12&&Math.abs(u-Math.floor(a*.42))===0)c=scale(c,.36);
   }
  }
  for(let k=0;k<3;k++)buf[i+k]=c[k];
 }
 }}
 return buf;
}
for(const [row,[id,o]] of Object.entries(Object.entries(OUTFITS))){
 [o.shirt,o.pants,o.sash,o.leather,o.metal]=palettes[row];
 for(let s=0;s<4;s++){
  const top=decorate(shirt(o),o,false,s),bottom=decorate(pants(o),o,true,s);
  for(const [kind,img] of [['shirt',top],['pants',bottom]])writePng(path.join(out,kind+'_'+id+'_'+s+'.png'),W,H,img);
  for(let y=0;y<288;y++)for(let x=0;x<288;x++){
   const X=x-16,Y=y-16,L=Y>=128,body=!L&&X>=64&&X<192;
   const p=((+row*288+y)*1152+288*s+x)*4;
   let c=[26,25,33];
   if(Y>=0&&Y<256&&X>=0&&X<256&&(!L||X>=64&&X<192)){
    const map=body?TORSO:X<128?LIMB_R:LIMB_L,[a,b]=map.front,idx=((b+Y%128)*W+a+(body?X-64:X%64))*4,img=L?bottom:top;
    c=img[idx+3]?img.subarray(idx,idx+3):[177,133,104];
   }
   preview.set([...c,255],p)
  }
 }
}
writePng(path.join(out,'Stages.png'),1152,1152,preview);

