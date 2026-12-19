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
  // Rozdarcia na siatce 4 px. Kryjąca podszewka pod tułowiem, prześwit na rękawie i kolanie.
  const cuts=body?[[25,63,1],[95,81,2],[80,48,3],[41,91,3]]:leg?[[32,57,part==='r'?1:2],[19,31,3],[43,76,3]]:[[35,part==='r'?27:44,part==='r'?1:2],[15,14,3]];
  if(front||back||(part==='r'?face==='right':face==='left'))for(let [cx,cy,start] of cuts){
   if(back){cx=w-cx;cy-=10;start++}else if(!front){start++;cy+=9}
   if(stage<start)continue;
   const sign=(cx+cy+start)%2===0?1:-1;
   const a=Math.floor((x-cx)/4),b=Math.floor((y-cy)/4),u=Math.abs(a),v=Math.abs(b+Math.round(a*sign*(start===2?.32:.65)+(u>2?.7:0)));
   if((a===-1&&b===2||a===2&&b===1)&&stage===3)c=scale(c,.55);
   const q=u+v*2.7+.9*noise(a*3,b*3)-(2.3+(stage-start)*1.12);
   if(q<2.8)c=scale(c,.52);
   if(q<1.6)c=scale(ivory,.55+.25*r);
   if(q<.6)c=dark;
   if(q<-.25){c=scale(dark,.64+.28*r);if(!body&&y>20&&y<80)buf[i+3]=0}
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
