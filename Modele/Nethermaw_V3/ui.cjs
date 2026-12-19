const {writePng}=require('../../assets/faces/png.js'),path=require('path'),fs=require('fs');
const out=path.join(__dirname,'UI');fs.mkdirSync(out,{recursive:true});
const rgb=h=>h.match(/../g).map(s=>parseInt(s,16));
function sprite(name,w,h,fn){
 let data=Buffer.alloc(w*h*4);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const color=fn(x,y);if(!color)continue;
  const [r,g,b,a=255]=rgb(color);data.set([r,g,b,a],(y*w+x)*4)
 }
 writePng(path.join(out,name+'.png'),w,h,data)
}
const frames={Default:['181720','927859','e0c49a'],Hover:['30282a','ebbf80','fff0c6'],Pressed:['0a1016','508879','b0dfcb'],Selected:['113331','4ebdad','adffdc'],Disabled:['19181f','534d54','978d88'],Danger:['36151d','d65360','ffb59d'],Panel:['0e0e19ef','74654e','edc99b'],Input:['0a0b13','76644f','c4b099']};
fs.writeFileSync(path.join(out,'Palette.json'),JSON.stringify(frames,null,2))
for(const [id,[bg,line,edge]] of Object.entries(frames)){
 sprite(id,64,32,(x,y)=>{
 const u=Math.min(x,63-x),v=Math.min(y,31-y),p=u+v;
 if(p<7||!u||!v)return null;
 if(p===7||p===8)return edge;
 if(u===1||v===1)return p<12?edge:line;
 if(u<11&&v<11){
  if(u===v&&u<=8)return edge;
  if((u===4||v===4)&&p<15)return line;
  if((u===6||v===6)&&p===11)return edge;
 }
 if(id==='Selected'&&Math.abs(u-7)+Math.abs(v-7)<3)return edge;
 if(id==='Hover'&&u<5)return edge;
 if(v===3&&u>9)return y<10?line+'70':'0c0910';
 return bg
 })
}
const bars={HP:['e96876','ffb79b'],XP:['4bbcaf','bdfde2'],Stamina:['ebbd65','fff0b6'],Rhythm:['bc88de','e4c2ed'],Hunger:['e99756','ffd392'],Thirst:['62b8e3','baefff'],Empty:['272634','494554']};
for(const [id,[body,shine]] of Object.entries(bars)){
 sprite('Fill_'+id,16,8,(x,y)=>x===15||x+y<2||x+y>19?'100e17':id==='Rhythm'?y===0?shine:y===7?'161326':body:y===0?shine:y===7?'100f19':y===6?body+'cf':y===1&&x<6?shine:body)
}
function line(x,y,a,b,c,d,w=.6){
 const dx=c-a,dy=d-b,t=Math.max(0,Math.min(1,((x-a)*dx+(y-b)*dy)/(dx*dx+dy*dy)));
 return Math.hypot(x-a-dx*t,y-b-dy*t)<=w
}
for(const name of [...Object.keys(bars).slice(0,-1),'Back','Next','Check','Close','Lock','Sword','Camp','Whistle','Bag','Eye','Flask','Leaf']){
 const [base,lit]=bars[name]||['d1a96c','ffe2b4'];
 sprite('Icon_'+name,16,16,(x,y)=>{
 const a=Math.abs(x-7.5),b=y-7,L=(...args)=>line(x,y,...args),D=(cx,cy)=>Math.hypot(x-cx,y-cy);
 let mask=false;
 switch(name){
 case 'HP':mask=y<=7?Math.min(D(4.5,5.5),D(10.5,5.5))<4:a+b<7.5;break;
 case 'XP':mask=a*1.6+Math.abs(b)<7&&(a*1.6+Math.abs(b)>4||a<1);break;
 case 'Stamina':mask=y<=8?x>=8-y*.74&&x<=13-y*.56:x>=10-y*.39&&x<=20-y;break;
 case 'Rhythm':mask=L(1,9,4,9)||L(4,9,6,2)||L(6,2,9,13)||L(9,13,12,6)||L(12,6,14,8);break;
 case 'Hunger':mask=D(10,5)<4.6||L(3,12,10,5,1.3)||D(2,11)<1.6||D(4,13)<1.6;break;
 case 'Thirst':mask=D(7.5,9.5)<5.2||y<=10&&a<=.57*y;break;
 case 'Back':case 'Next':mask=Math.abs((name==='Next'?11-x:x-4)-Math.abs(b))<1.6&&Math.abs(b)<7;break;
 case 'Check':mask=L(2,8,6,12,1.2)||L(6,12,14,3,1.2);break;
 case 'Close':mask=L(3,3,12,12,1)||L(3,12,12,3,1);break;
 case 'Lock':mask=y>=7&&y<14&&a<6&&!(a<1&&y>8&&y<12)||y<8&&Math.abs(D(7.5,6)-3.5)<1;break;
 case 'Sword':mask=L(5,10,13,2,1.5)||L(2,13,5,10,1)||L(2,7,8,13,.9);break;
 case 'Camp':mask=L(1,14,14,11)||L(1,11,14,14)||D(8,7)<3.7&&D(8,9)>1.9||L(6,6,9,1,1);break;
 case 'Whistle':mask=Math.abs(D(6,9)-4)<1.6||x>=6&&x<15&&y>=4&&y<=7;break;
 case 'Bag':mask=a<6&&y>3&&y<15&&(y!==8||a<1)||Math.abs(D(7.5,5)-3)<1;break;
 case 'Eye':mask=Math.abs(a*.65+Math.abs(b)-5)<1||D(7.5,7)<2;break;
 case 'Flask':mask=D(7.5,10)<4.8&&y!==8||a<2&&y>1&&y<7||a<3&&y===2;break;
 case 'Leaf':mask=D(4,3)<10&&D(12,12)<10&&x+y!==15||L(2,14,6,10);break
 }
 return !mask?null:y<5||x===4&&y<10?lit:base
 })
}
sprite('Sigil',32,32,(x,y)=>{
 let u=Math.min(x,31-x),l=(...a)=>line(u,y,...a);
 if(Math.abs(x-15.5)*1.8+Math.abs(y-15)<5.6)return x<16?'a1ffe7':'29b4ad';
 if(l(15,2,5,11,1.4)||l(5,11,8,21,1.8)||l(8,21,14,28,1.3)||l(8,10,11,14,1)||l(5,11,1,9,.9)||l(8,21,11,18,.9))return y<15?'f6e1bb':'bd9363';
 return null
})
