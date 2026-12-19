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
const frames={Default:['1a1922','857662','dcc59b'],Hover:['2b272a','c8a77a','ffe6b4'],Pressed:['100f16','827052','bea174'],Selected:['113132','4aa99c','9af4db'],Disabled:['15151b','403e46','696772'],Danger:['361821','b84a56','ff927a'],Panel:['0d0e16ee','6c6156','d0b989'],Input:['0d0d15','544954','ad9874']};
for(const [id,[bg,line,edge]] of Object.entries(frames)){
 sprite(id,64,32,(x,y)=>{
  const u=Math.min(x,63-x),v=Math.min(y,31-y),d=Math.min(u,v,u+v-6);
  if(d<0)return null;
  if(!d)return u<=9&&v<=9?edge:line;
  if(d===1&&u+v<8)return edge;
  if((u===3&&v<=8||v===3&&u<=8)&&u+v>8)return line;
  if(u===6&&v===6)return edge;
  if(id==='Selected'&&Math.abs(u-6)+Math.abs(v-15)<4)return edge;
  if(d===2&&y<4)return line+'65';
  return bg
 })
}
const bars={HP:['ae334c','fa7b71'],XP:['238c87','8bf1d5'],Stamina:['bb8540','ffe5a0'],Rhythm:['85579f','db9afa'],Hunger:['ac5927','ffbd64'],Thirst:['3575a4','82d6ef'],Empty:['272634','403b49']};
for(const [id,[body,shine]] of Object.entries(bars)){
 sprite('Fill_'+id,16,8,(x,y)=>y===0?shine:y===7?'100f19':x===15?'14121d':y===6?body+'bd':(y===1&&x<6?shine:body));
}
const icons={
 HP:['01100110','13311321','13222221','12222221','01222210','00122100','00011000'],
 XP:['0003000','0032300','0321230','3211123','0122210','0012100','0001000'],
 Stamina:['0000333','0003320','0033200','0333330','0002300','0023000','0230000','0200000'],
 Hunger:['0001110','0013321','0133221','0122210','0011100','0310000','3300000'],
 Thirst:['0003000','0033000','0032300','0322230','0322223','0332222','0122221','0011110'],
 Rhythm:['00000000','00030000','00030020','00323030','33223223','00200220','00000200'],
 Next:['0300000','0330000','0033000','0003300','0033000','0330000','0300000'],
 Back:['0000030','0000330','0003300','0033000','0003300','0000330','0000030'],
 Close:['3300033','0330330','0033300','0003000','0033300','0330330','3300033'],
 Check:['0000003','0000033','0000330','3003300','3333000','0330000'],
 Lock:['0011100','0130310','0130310','1222221','1321321','1221221','0111110'],
 Sword:['0000033','0000323','0003230','2032300','0233000','0322000','3000200']
};
for(const [name,rows] of Object.entries(icons)){
 const [body,shine]=bars[name]||['b09267','f0dbab'];
 sprite('Icon_'+name,16,16,(x,y)=>[null,'514454',body,shine][rows[y>>1]?.[x>>1]])
}
