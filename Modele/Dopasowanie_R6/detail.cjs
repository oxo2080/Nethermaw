require('../Living_R6/library');require('../Living_R6/rig');require('../Motion_R6/motion');require('../Living_R6/portrait')
const data=require('./Detail.json'),draw=Portrait(440,440)
const rigs=['02','06','09'].map((key,i)=>{
 let nodes=Motion.build('Insectoid',i===1?'Moth':'Mantis',i===2?2:0,{hair:12,noHat:true,collar:1})
 const head=nodes.find(n=>n.name==='Head')
 // Górna powierzchnia głowy na Y=2.1 jak w przybliżeniu R6 z fit.py.
 for(let k=1;k<head.a.length;k+=6)if(head.a[k]>1.04)head.a[k]=1.1
 for(let [name,v] of Object.entries(data))if(name.startsWith(key)){
  nodes.push({...v,p:[v.p[0],v.p[1]+2.1,v.p[2]],name,rig:nodes.rig,parent:head})
 }
 return nodes
})
const ff=require('child_process').spawn('ffmpeg',['-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','1320x440','-framerate','30','-i','pipe:0','-pix_fmt','yuv420p','-c:v','libx264','-crf','15','-movflags','+faststart','Detail.mp4'],{stdio:['pipe','ignore','inherit'],windowsHide:true})
ff.on('exit',code=>process.exitCode=code||0)
async function run(){
 const base=Buffer.alloc(1320*440*4)
 for(let y=0;y<440;y++)for(let x=0;x<1320;x++){
 let k=4*(y*1320+x),l= Math.max(0,1-Math.hypot(x%440-220,y-210)/290)
 base.set([10+l*27,18+l*39,24+l*42,255],k)
 }
 for(let frame=0;frame<240;frame++){
 const dst=Buffer.from(base),t=frame/30
 rigs.forEach((nodes,j)=>{
 let px=draw(nodes,t,.28+.58*Math.sin(t*.85+j*.3),4.52,2.1,1.31)
 for(let k=0;k<px.length;k+=4)if(px[k+3])dst.writeUInt32LE(px[k]+256*px[k+1]+65536*px[k+2]+4278190080,Math.floor(k/1760)*5280+j*1760+k%1760)
 })
 if(!ff.stdin.write(dst))await new Promise(r=>ff.stdin.once('drain',r))
 }
 ff.stdin.end()
}
run()