// Wykorzystuje zamrożony generator, zmienia jedynie lokalną kopię w katalogu roboczym.
const fs=require('fs'),path=require('path'),cp=require('child_process');
const root=path.resolve(__dirname,'../../assets'),dest=path.join(__dirname,'Hair');
fs.mkdirSync(dest,{recursive:true});
let js=fs.readFileSync(path.join(root,'hair/hairgen.js'),'utf8')
.replace('require("../faces/png.js")','require("../../../assets/faces/png.js")')
.replace('"../faces/v2"','"../../../assets/faces/v2"')
.replace('"r6_head.bbmodel"','"../../../assets/hair/r6_head.bbmodel"')
.replace('const tp = taper(st, sv[i]);',`const tp = taper(st, sv[i]) * (point ? 1 - .16*sv[i]**2 : 1);`)
.replace('ht = (st.t / 2) * tp','ht = (st.t / 2) * tp * (point ? .92 : 1)')
.replace('add(add(c, Sd, -hw), N, ht)','add(add(c, Sd, -hw), N, ht*(point ? .68 : 1))')
.replace('0.16 * w','0.085 * w').replace('0.34 * w','0.17 * w');
let a=js.indexOf('let v = y < 2'),b=js.indexOf('put(k * 8',a);
if(a<0||b<a)throw Error('Zmieniony format źródła');
js=js.slice(0,a)+`// Miękkie przejście od korzeni do końcówek, łamany refleks i wąskie pasma.
 let v=.58+.24*Math.sin(Math.min(1,y/18)*Math.PI)-.12*y/31;
 const ring=7+(k%3)+Math.floor(Math.abs(hi-x)*.55), d=Math.abs(y-ring);
 if(d<3 && x>0 && x<7) v+=(1-d/3)*(.08+.15*(Math.abs(x-hi)<2));
 if(x===hi && y<19)v+=.055;
 if(x===dark)v-=.09;
 if(x===0||x===7)v*=.83;
 if((x+k)%5===0&&y>16)v-=.035;
 `+js.slice(b);
let file=path.join(dest,'build.cjs');
fs.writeFileSync(file,js);
try{cp.execFileSync(process.execPath,[file,'pack'],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
