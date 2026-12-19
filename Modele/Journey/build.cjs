// Wspólne modele i materiały pozostają w Living_R6. Pobieramy tylko kod podglądu i teksty gry.
const fs=require('fs')
process.chdir(__dirname)
const source=fs.readFileSync('../Living_R6/Nethermaw.html','utf8')
function section(a,b){const x=source.indexOf(a),y=source.indexOf(b,x+1);if(x<0||y<0)throw Error(a);return source.slice(x,y)}
let head=source.slice(0,source.indexOf('<script>')).replaceAll('src="library','src="../Living_R6/library').replaceAll('src="rig','src="../Living_R6/rig').replaceAll('src="portrait','src="../Living_R6/portrait').replace('Living R6','Expedition').replace('</style>','</style><link rel="stylesheet" href="journey.css">')
fs.writeFileSync('Nethermaw.html',head+'<dialog></dialog><script src="view.js"></script><script src="journey.js"></script></html>')
let strings=fs.readFileSync('../../src/shared/Config/Strings.luau','utf8')
let burdens=[...strings.slice(strings.indexOf('Burdens = table')).matchAll(/name = "([^"]+)",\s*minus = "([^"]+)",\s*plus = "([^"]+)"/g)].map(m=>m.slice(1,4)).slice(0,12)
if(burdens.length!==12)throw Error('Burdens')
let view=section('const $=','function menu()')+section('function field(','function creator()')+section('function show(i)','function keep()')+section('function model(i)','onkeydown=')
view=view.replace("$('#model').href='GLB/'","$('#model').href='../Living_R6/GLB/'").replace("if(reduce){index=to;creator();return}","if(reduce){index=to;settle();return}").replace('yaw=.28;creator();return','yaw=.28;settle();return').replace("if(roll)return\n const to","if(roll||step!==1)return\n const to").replace("if(edit&&t-last", "if(edit&&!document.hidden&&t-last")
view=view.replaceAll("$('canvas')","$('#figure')")
fs.writeFileSync('view.js','const burdens='+JSON.stringify(burdens)+'\n'+view)
