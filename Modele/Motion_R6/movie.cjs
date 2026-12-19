const fs=require('fs'),path=require('path')
require('../Living_R6/library');require('../Living_R6/rig');require('./motion');require('../Living_R6/portrait')
const draw=Portrait(420,510)
const ff=require('child_process').spawn('ffmpeg',['-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','1280x720','-framerate','30','-i','pipe:0','-pix_fmt','yuv420p','-c:v','libx264','-crf','16','-movflags','+faststart','Showcase.mp4'],{stdio:['pipe','ignore','inherit'],windowsHide:true})
ff.on('exit',code=>process.exitCode=code||0)
async function run(){
for(const [i,names] of ['Lupine Moth Feline','Human Ursine Mantis','Feline Avian Stoneheart','Beetle Moth Spider'].entries()){
 const base=fs.readFileSync(path.join(process.argv[2],'board'+i+'.raw'))
 const clip=Motion.clipNames[i]
 const models=names.split(' ').map((line,j)=>{
 let race=Object.keys(LIB.races).find(k=>LIB.races[k].lines.includes(line))
 let nodes=Motion.build(race,line,[[2,1,0],[1,1,2],[0,2,1],[1,2,1]][i][j])
 Motion.play(nodes,clip);return nodes
 })
 const length=[180,112,112,132][i]
 for(let frame=0;frame<length;frame++){
 const dst=Buffer.from(base),t=frame/30
 models.forEach((nodes,j)=>{
 let line=nodes.rig.line,d=Motion.duration(line,clip)
 const yaw=[[.55,2.77,.91],[1.02,1.14,.86],[1.23,1.93,.89],[2.52,2.93,2.55]][i][j]
 const span=[[6.8,8.35,7],[6.9,7,7.4],[7.6,8.1,7.3],[8.65,9.45,8.9]][i][j]
 const s=i===3?Math.min(d,Math.max(0,(t%2.2-.08*j)*.72)):t%d
 const px=draw(nodes,s,yaw+.11*Math.sin(t*.92),span,196*span/420-3,1.16)
 for(let p=0;p<px.length;p+=4)if(px[p+3]){
 const k=4*((105+Math.floor(p/1680))*1280+10+j*420)+p%1680
 dst[k]=px[p];dst[k+1]=px[p+1];dst[k+2]=px[p+2]
 }
 })
 if(!ff.stdin.write(dst))await new Promise(r=>ff.stdin.once('drain',r))
 }
}
ff.stdin.end()
}
run()