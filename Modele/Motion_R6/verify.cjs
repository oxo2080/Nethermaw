const fs=require('fs'),assert=require('assert')
require('../Living_R6/library');require('../Living_R6/rig');require('./motion');require('../Living_R6/portrait')
const manifest=require('./manifest'),{tracks}=require('./Tracks'),draw=Portrait(168,204)
const seen=new Set(),report={poses:0,models:0,worstGroundError:0,loopFrames:0}
for(let m of manifest){
 let i=LIB.races[m.race].variants.findIndex(v=>v.key===m.variant),nodes=Motion.build(m.race,m.line,i)
 for(let [c,{duration:d,map}] of Object.entries(m.clips)){
 Motion.play(nodes,c)
 for(let [name,paths] of Object.entries(map)){
 assert(!/Diadem|_Neck_|Shard|Sash|Heartstone|_Mount|Canopy|Korona|Pioropusze/.test(name))
 for(let [key,id] of Object.entries(paths)){
 const seq=tracks[id];assert.equal(seq.length,Math.round(d*24)+1)
 if(key==='rotation')for(let q of seq)assert(Math.abs(Math.hypot(...q)-1)<.00001)
 }
 }
 let px=draw(nodes,d*.45,.67,9.7,.3,1)
 assert(px.some(x=>x>0))
 if(seen.has(m.line))continue
 for(let k=0;k<=240;k++){
 const s=d*k/240
 const feet=nodes.filter(n=>n.name.startsWith('Leg_')).map(n=>{
 let {rotation:[x,,,w],translation:[,y]}=Motion.pose(n,s)
 let low=99
 for(let j=0;j<n.a.length;j+=6)low=Math.min(low,y+(1-2*x*x)*n.a[j+1]-2*x*w*n.a[j+2])
 return low+3
 })
 const ground=Math.min(...feet)
 assert(ground>=-1e-6,[m.line,c,k,ground])
 if(c==='Walk'||c==='Run'&&k%120<=79){
 report.worstGroundError=Math.max(report.worstGroundError,Math.abs(ground))
 assert(ground<1e-6,[m.line,c,k,ground])
 }
 report.poses++
 }
 report.loopFrames+=Math.round(d*24)
 }
 seen.add(m.line);report.models++
}
report.lineages=seen.size
console.log(report)
new Function(fs.readFileSync('Nethermaw.html','utf8').split('<script>')[1].split('</script>')[0])
