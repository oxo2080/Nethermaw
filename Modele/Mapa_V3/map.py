# Model w studach, układ Blendera X,Y,Z odpowiada X,-Z,Y w grze.
import bpy as b, math, random, json, os
from pathlib import Path
from mathutils import Vector as V,Matrix
from math import sin,cos,pi,radians as rad
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;root=Path(__file__).parent.resolve()
rng=random.Random(144);R=rng.uniform;pick=rng.choice
P={'rock':'38404c','shelf':'636665','shade':'242438','blue':'344759','wall':'deb77e','plaster':'f5d399','oak':'714032','wood':'995239','board':'b7774c','beam':'412731','iron':'222337','brass':'d79b50','edge':'ffd990','roof':'20505b','tile':'32727a','red':'9e3836','scarlet':'de6842','moss':'59713e','grass':'87a747','fern':'adc553','leaf':'397659','deep':'1c5951','bark':'473039','vein':'704438','water':'2fabb3','foam':'bffff3','lamp':'ffac45','jade':'51fddd','cloth':'faddaa','dirt':'ad8457','violet':'8a609a'}
P.update(pine='164652',mint='65a55b',stone='9d9882',sand='947b62',dust='a98c6b',gold='ffda36',sky='56cefb',grass='71994a',moss='527938',leaf='287555',rock='455367',blue='405e78',deep='205660')
P.update(grass='65734c',moss='495c41',fern='948b57',straw='b79b65',rock='585651',shelf='716d62',shade='464748',blue='465158',pine='263d35',deep='1f3331',leaf='34483b',mint='45563e',sand='938268',dirt='89765f',roof='36454a',tile='405157',wall='a28969',plaster='c5b293',oak='614c3a',red='754536',scarlet='8c5541',lamp='ffb966',brass='a18150',cloth='b4a482')
def linear(h):return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4]]
mats={}
for k,h in P.items():
 m=b.data.materials.new(k);m.use_nodes=True;col=(*linear(h),1);m.diffuse_color=col;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=col
 bs.inputs['Roughness'].default_value=.79
 if k in ['lamp','jade','foam','gold','sky']:
  bs.inputs['Emission Color'].default_value=col;bs.inputs['Emission Strength'].default_value={'lamp':1.8,'jade':2,'foam':.4,'gold':.65,'sky':.65}[k]
 mats[k]=m
groups={};group='Brink'
def geo(v,f,k):
 a,g,c=groups.setdefault(group,([],[],[]));n=len(a);a.extend(v);g.extend([tuple(n+i for i in q) for q in f]);c.extend([k]*len(f))
def box(p,s,k,ang=0,M=None):
 if M is None:M=Matrix.Rotation(ang,3,'Z')
 geo([V(p)+M@V((x*s[0]*.5,y*s[1]*.5,z*s[2]*.5)) for z in [-1,1] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],k)
def line(a,d,w,k,h=None):
 a,d=V(a),V(d);q=d-a;box((a+d)/2,(w,h or w,q.length),k,M=q.to_track_quat('Z','Y').to_matrix())
def rod(a,d,r,t,k,n=8):
 a,d=V(a),V(d);M=(d-a).to_track_quat('Z','Y').to_matrix()
 v=[p+M@V((s*cos(2*pi*i/n),s*sin(2*pi*i/n),0)) for p,s in [(a,r),(d,max(.001,t))] for i in range(n)]
 geo(v,[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],k)
def cyl(x,y,z,r,h,k,n=12,t=None):rod((x,y,z),(x,y,z+h),r,r if t is None else t,k,n)
def blob(p,s,k,n=7):
 v=[V(p)+V((s[0]*cos((i+j*.37)*2*pi/n)*rr,s[1]*sin((i+j*.37)*2*pi/n)*rr,s[2]*(z+R(-.12,.12)))) for j,(rr,z) in enumerate([(.54,-.74),(1,0),(.68,.6)]) for i in range(n)]
 v.extend([V(p)+V((0,0,s[2]*z)) for z in [-1,1]])
 f=[]
 for i in range(n):
  l=(i+1)%n;f.extend([(3*n,l,i),(3*n+1,i+2*n,l+2*n)])
  for j in [0,n]:f.extend([(i+j,l+j,i+j+n),(i+j+n,l+j,l+j+n)])
 geo(v,f,k)
def ring(p,r,w,k,vertical=False,n=24):
 def pt(i):
  a=2*pi*i/n
  return V(p)+V((cos(a)*r,0 if vertical else sin(a)*r,sin(a)*r if vertical else 0))
 for i in range(n):line(pt(i),pt(i+1),w,k)
def beacon(x,y,z):
 cyl(x,y,z,.24,4.7,'beam',6);cyl(x,y,z+4.5,.51,.28,'brass',6);cyl(x,y,z+4.78,.44,1.05,'lamp',6);cyl(x,y,z+5.83,.77,.56,'iron',6,.08)
def house(x,y,w,d,h,col,stucco):
 z=0;roof=h+w*.37
 box((x,y,h/2),(w,d,h),stucco)
 box((x,y,1),(w+.34,d+.34,2),'shelf')
 for i in [-1,1]:
  for j in [-1,1]:box((x+i*w/2,y+j*d/2,h/2),(.56,.56,h+.3),'beam')
 for a in range(0,int(h)+1,7):box((x,y,a+.17),(w+.66,d+.66,.48),'oak')
 for j in range(round(h/7)):
  Z=j*7+3.8
  for i in [-1,0,1]:
   X=x+i*w*.315;Y=y-d/2-.23
   if i==0 and j==0:
    box((X,Y,2.72),(3.8,.46,5.44),'beam');box((X,Y-.24,2.56),(3.15,.22,5),'wood')
    for s in [-1,1]:box((X+s*1.72,Y-.19,2.7),(.26,.35,5.4),'brass')
    continue
   for xx,yy,ww,dd in [(X,Y,2.35,.27),(x+w/2+.18,y+i*d*.31,.27,2.35)]:
    box((xx,yy,Z),(ww+.48,dd+.48,3.8),'beam');box((xx,yy,Z),(ww+.58 if ww<1 else ww,dd+.58 if dd<1 else dd,3.16),'lamp')
    box((xx,yy,Z),(ww+.68 if ww<1 else .17,dd+.68 if dd<1 else .17,3.23),'oak');box((xx,yy,Z),(ww+.69,dd+.69,.21),'oak')
  for sign in [-1,1]:
   X=x+sign*w*.17;box((X,y-d/2-.16,Z),(.32,.43,7),'oak')
 for s in [-1,1]:
  Y=y+s*d*.5
  geo([(x-w/2,Y,h),(x+w/2,Y,h),(x,Y,roof)],[(0,1,2) if s<0 else (2,1,0)],stucco)
  line((x,Y,h),(x,Y,roof),.47,'beam')
  for i in [-1,1]:line((x,Y,h),(x+i*w*.28,Y,h+w*.155),.31,'oak')
 for side in [-1,1]:
  a=side*math.atan(.74);M=Matrix.Rotation(a,3,'Y')
  for j in range(6):
   u=(w/2+1.6)*(j+.5)/6
   box((x+side*u,y,roof-.74*u+.38),((w/2+1.6)*1.25/6+.22,d+3,.65),col if j%2==0 else ('tile' if col=='roof' else 'scarlet'),M=M)
  for s in [-1,1]:line((x,y+s*(d/2+1.55),roof+.63),(x+side*(w/2+1.7),y+s*(d/2+1.55),h-.54),.62,'brass')
 box((x,y,roof+.66),(.85,d+4,.85),'beam')
 box((x+w*.29,y+2,roof-1),(2,2,7),'rock');box((x+w*.29,y+2,roof+2.6),(2.65,2.65,.7),'brass')
# Plac gildii
for i in range(-4,5):
 for j in range(-2,3):
  box((-40+i*4,j*3,-.08),(3.94,2.95,.22),pick(['shelf','shelf','rock']))
for r in [6.4,5.25,2]:ring((-42,0,.088),r,.114,'brass')
for i in range(8):
 a=pi*i/4
 line((-42+2*cos(a),2*sin(a),.1),(-42+5.25*cos(a),5.25*sin(a),.1),.115,'edge')
group='Guild'
house(-51,16,19,12,21,'roof','plaster')
house(-33,15,13,11,14,'red','wall')
house(-66,5,12,15,14,'roof','wall')
house(-60,-14,14,12,7,'red','plaster')
group='BellTower'
for h,r,t,k in [(0,5,5,'rock'),(17,5.6,5.6,'brass'),(18,4.6,4.2,'wall'),(26,5.3,5.3,'oak'),(27,4.5,4.5,'roof'),(34,6.6,.38,'roof')]:
 cyl(-22,8,h,r,{0:17,17:1,18:8,26:1,27:7,34:11}[h],k,8,t)
for i in range(8):
 a=i*pi/4
 cyl(-22+cos(a)*4.46,8+sin(a)*4.46,18,.27,16,'beam',6)
 cyl(-22+cos(a)*4.01,8+sin(a)*4.01,28,.69,4.2,'lamp',6)
cyl(-22,8,44,.16,6,'brass');box((-19.4,8,48),(5,.21,2.1),'red')
ring((-22,3.54,21.8),3,.46,'brass',True,16)
for a in [1.32,3.65]:line((-22,3.25,21.8),(-22+cos(a)*2.3,3.25,21.8+sin(a)*2.3),.25,'beam')
group='Market'
for x,y in [(-43,-14),(-30,-12),(-66,-6)]:
 for i in [-1,1]:
  for j in [-1,1]:cyl(x+i*4.4,y+j*2.7,0,.19,7.5,'beam',6)
 box((x,y+1.9,1.34),(9,2,2.68),'oak')
 for j in range(7):
  k='red' if j%2==0 else 'cloth'
  box((x+(j-3)*1.48,y,7.55),(1.49,7,.35),k,M=Matrix.Rotation(-.19,3,'X'))
  box((x+(j-3)*1.48,y+3.45,6.37),(1.49,.18,1.1),k)
  cyl(x+(j-3)*1.1,y+1.8,2.7,.37,R(.42,1.38),pick(['jade','brass','iron']),6)
for x,y in [(-52,6),(-25,-6),(-23,6),(-57,-6),(-34,6)]:beacon(x,y,0)
from mathutils.kdtree import KDTree
from mathutils.noise import noise
def clamp(v):return min(1,max(0,v))
def smooth(t):
 t=clamp(t);return t*t*(3-2*t)
def field(x,y,s):return noise(V((x/s,y/s,1.31)),noise_basis='PERLIN_NEW')
# Oś szlaku, gładkie zakręty
controls=[(-55,0),(-32,0),(-16,0),(6,-9),(33,-17),(61,-24),(74,-34),(73,-47),(60,-55),(23,-61),(-5,-70),(-38,-73),(-62,-82),(-74,-95),(-71,-108),(-55,-114),(-26,-117),(9,-129),(33,-133),(49,-134)]
q=[V((x,y,0)) for x,y in controls];q=[q[0]]+q+[q[-1]]
path=[];length=0
for j in range(len(q)-3):
 a,m,n,d=q[j:j+4]
 for i in range(32):
  t=i/32;p=.5*(2*m+(n-a)*t+(2*a-5*m+4*n-d)*t*t+(-a+3*m-3*n+d)*t**3)
  if path:length+=(p-path[-1]).xy.length
  p.z=-max(0,length-39)*.258
  path.append(p)
for p in path:p.z=max(-96,p.z*96/(.258*(length-39-21)))
path.append(V((49,-134,-96)))
print('DIST',length,path[-2],flush=True)
kd=KDTree(len(path))
for i,p in enumerate(path):kd.insert((p.x,p.y,0),i)
kd.balance()
def trail(x,y):
 p=V((x,y,0));_,i,_=kd.find(p)
 def project(i):
  a=path[i];u=path[i+1]-a
  f=clamp((p-a).xy.dot(u.xy)/max(.00001,u.xy.length_squared))
  w=a+u*f
  return (p-w).xy.length,w.z
 return min(project(max(0,i-1)),project(min(len(path)-2,i)))
def land(x,y):
 d,z=trail(x,y)
 v=field(x,y,34);w=field(x,y,10)
 h=.755*(y+10)+v*27+w*6+field(x,y,4)*2+max(0,abs(x)-86)*1.02
 h-=max(0,-153-y+v*15)*2.6
 if x<-15 and y>-27:h*=smooth(max((-x-77)/16,(-y-19)/8,(y-25)/22))
 h*=smooth(max(0,(-x-76)/15,(x+16)/16,(-y-20)/12,(y-25)/25))
 h=h+(z-h)*(1-smooth((d-5.8)/11))
 h+=(-96-h)*(1-smooth((math.hypot(x-50,y+134)-16)/9))*smooth((d-5)/6) if x<35 else (-96-h)*(1-smooth((math.hypot(x-50,y+134)-16)/9))
 return h
group='Hillside'
verts=[];faces=[];ks=[]
nx=151;ny=142
for j in range(ny):
 for i in range(nx):
  x=-150+i*2;y=-211+j*2
  verts.append((x,y,land(x,y)))
  if i and j:
   a=j*nx+i
   for f in [(a-nx-1,a-nx,a),(a-nx-1,a,a-1)]:
    u,v,w=[V(verts[k]) for k in f];p=(u+v+w)/3;x,y,h=p
    d,z=trail(x,y);s=(v-u).cross(w-u).normalized().z
    k='grass' if field(x,y,13)>0 else 'moss'
    if s<.79:k='rock' if field(x,y,15)<0 else 'shelf'
    if s<.52:k='shade'
    if d<5.2+field(x,y,6)*1.7:k='sand' if field(x,y,9)>0 else 'dirt'
    if -75<x<-15 and -22<y<24:k='dirt'
    if (x-49)**2+(y+134)**2<94:k='sand'
    faces.append(f);ks.append(k)
geo(verts,faces,'grass');groups[group][2][:]=ks
def fir(x,y,z,h,near):
 rod((x,y,z-4),(x,y,z+h*.97),h*.043,.1,'bark',6)
 for i in range(8 if near else 5):
  t=i/(8 if near else 5);r=h*(.18-.137*t)
  Z=z+h*(.24+.74*t)
  n=11 if near else 7
  a=R(0,6);pts=[(x,y,Z+h*(.24-.08*t)),(x,y,Z-.04*h)]
  for l in range(n):
   u=l*2*pi/n+a;rad=r*R(.65,1.24)
   pts.append((x+rad*cos(u),y+rad*sin(u),Z+R(-.07,.05)*h))
  geo(pts,[(k,l+2,2+(l+1)%n) if k==0 else (k,2+(l+1)%n,l+2) for l in range(n) for k in [0,1]],pick(['deep','pine','leaf'] if i<4 else ['leaf','pine','mint']))
group='Stone'
for i in range(445):
 x=R(-124,124);y=R(-165,44);d,_=trail(x,y)
 if (x<-10 and y>-29) or d<9 or (x-49)**2+(y+134)**2<350:continue
 r=min(d-6,R(2,13));z=land(x,y)
 blob((x,y,z-r*.44),(r,r*.76,r*R(.83,1.83)),pick(['rock','shade','shelf']),5)
group='Forest'
for i in range(272):
 x=R(-133,133);y=R(-158,47);d,_=trail(x,y)
 if (x<-10 and y>-26 and x>-82 and y<29) or d<10 or (x-49)**2+(y+134)**2<345:continue
 if abs(x)<75 and -147<y<-26 and R(0,1)<.7:continue
 z=land(x,y);fir(x,y,z,R(13,36) if abs(x)<82 else R(17,52),abs(x)<85)
group='Verge'
for i in range(920):
 p=pick(path[70:-5]);x=p.x+R(-10,10);y=p.y+R(-10,10);d,_=trail(x,y)
 if d<4.2 or d>9.6:continue
 z=land(x,y)
 if i%3==0:
  r=R(.35,1.5);blob((x,y,z-.19),(r,r*.76,r*.65),'shelf',5)
 else:
  for j in range(7):
   u=x+R(-.5,.5);v=y+R(-.5,.5)
   geo([(u-.17,v,z-.35),(u+.17,v+.12,z-.35),(u+R(-.54,.54),v+R(-.6,.6),z+R(.3,1.54))],[(0,1,2)],pick(['fern','grass','straw']))
group='Markers'
for j in range(87,len(path)-18,28):
 p=path[j];a=(path[j+1]-p).normalized();r=V((a.y,-a.x,0)).normalized()
 x,y,_=p+r*5.45;z=land(x,y)
 cyl(x,y,z-1,.21,4.6,'beam',6);cyl(x,y,z+2.7,.23,.42,'red',6)
 if j%56==31:
  cyl(x,y,z+3.6,.36,.91,'lamp',6);cyl(x,y,z+4.5,.55,.49,'iron',6,.08)
 else:box((x,y,z+3.2),(2.7,.25,.7),'oak',math.atan2(a.y,a.x))
group='Ridges'
for side in [-1,1]:
 for j in range(4):
  for i in range(24):
   x=side*(155+j*37+R(-20,20));y=-370+i*24
   z=R(-62,38)+j*26+.39*y
   blob((x,y,z-114),(R(34,58),R(34,57),R(87,146)),pick(['blue','rock','shade']),6)
for i in range(25):
 x=R(-230,230);y=R(80,158)
 blob((x,y,-34),(R(27,65),55,R(83,166)),'blue',6)
box((0,-130,-325),(1300,1300,3),'blue')

group='Gravel'
for i in range(1100):
 p=pick(path[80:-30]);x=p.x+R(-6,6);y=p.y+R(-6,6);d,_=trail(x,y)
 if d>5.2 or (d<2.8 and i%5):continue
 z=land(x,y);r=R(.05,.29)
 cyl(x,y,z-.1,r,R(.12,.19),pick(['dust','shelf','dirt','rock']),5,r*.72)
group='Timber'
for start,end in [(138,191),(201,244),(390,449)]:
 prev=None
 for i in range(start,end,5):
  p=path[i];a=path[i+1]-p;r=V((a.y,-a.x,0)).normalized()
  x,y,_=p+r*5.22*(1 if i<300 else -1)
  z=land(x,y);q=V((x,y,z))
  box((x,y,z+1),(.38,.4,4.2),'oak',R(-.26,.26))
  if prev:
   for h in [1.24,2.52]:
    u=V((0,0,h));line(prev+u,q+u,.23,'wood')
  prev=q

group='Horizon'
for side in [-1,1]:
 for j in range(22):
  y=-340+j*22;x=side*R(158,190);z=R(-2,44)+.34*y
  rod((x,y,-328),(x+R(-12,12),y,z),R(34,61),R(11,28),'blue',7)
for i in range(32):
 x=R(-260,260);y=R(-490,-390)
 rod((x,y,-340),(x+R(-20,20),y,R(-200,-82)),67,24,'blue',8)
group='Camp'
for i in range(10):
 a=i*pi/5;blob((48+cos(a)*2.2,-139+sin(a)*2.2,-95.61),(.79,.66,.68),'shelf',5)
for i in range(5):rod((48+cos(i),-139+sin(i),-95.9),(48+.4*cos(i),-139+.4*sin(i),R(-94,-92)),.7,.01,'lamp',5)
for x,y in [(42,-126),(58,-136)]:
 for s in [-1,1]:
  box((x+s*2.45,y,-92.95),(.33,10,7.95),'cloth' if x==42 else 'red',M=Matrix.Rotation(-s*.676,3,'Y'))
  for j in [5,-5]:line((x+s*5,y+j,-96),(x,y+j,-89.4),.29,'oak')
 box((x,y,-89.6),(.4,12,.44),'beam')
# Skala sceny 1 jednostka = 0,28 metra.
sc.unit_settings.system='METRIC';sc.unit_settings.scale_length=.28
objects={}
for name,(verts,faces,colors) in groups.items():
 mesh=b.data.meshes.new(name);mesh.from_pydata(verts,[],faces);assert not mesh.validate()
 ks=list(dict.fromkeys(colors))
 for k in ks:mesh.materials.append(mats[k])
 for p,k in zip(mesh.polygons,colors):p.material_index=ks.index(k)
 o=b.data.objects.new(name,mesh);sc.collection.objects.link(o);objects[name]=o
 mesh.calc_loop_triangles();print(name,len(mesh.loop_triangles))
b.context.view_layer.update()
dg=b.context.evaluated_depsgraph_get()
errors=[];count=0
for start,end in zip(path,path[1:]):
 a,d=V(start),V(end);r=(d-a).cross(V((0,0,1))).normalized();steps=max(1,math.ceil((d-a).length*2))
 for j in range(steps+1):
  for i in [-2,0,2]:
   p=a.lerp(d,j/steps)+r*i
   hit,pt,_,_,o,_=sc.ray_cast(dg,p+V((0,0,6)),(0,0,-1),distance=7)
   count+=1
   if not hit or abs(pt.z-p.z)>.45:errors.append((list(p),o.name if hit else 'gap',pt.z))
print('ROUTE',count,len(errors),errors[:8]);assert not errors
(root/'Route.json').write_text(json.dumps({'studMeters':.28,'xyzStuds':[[x,z,-y] for x,y,z in path],'samples':count,'issues':errors},indent=2))
# Plik wymiany w metrach, lokalna scena Blendera w studach.
for o in objects.values():o.scale=(.28,)*3
b.ops.export_scene.gltf(filepath=str(root/'Brink.glb'),export_format='GLB',export_apply=True,export_yup=True)
for o in objects.values():o.scale=(1,1,1)
# Drobne ziarno i przebarwienia podłoża w podglądzie Blender
for k in ['grass','moss','rock','shelf','shade','dirt','sand','bark','pine','leaf','mint','deep','wood']:
 nt=mats[k].node_tree;bs=nt.nodes.get('Principled BSDF');new=nt.nodes.new
 g=new('ShaderNodeNewGeometry');tex=new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=1.3;tex.inputs['Detail'].default_value=4
 nt.links.new(g.outputs['Position'],tex.inputs['Vector'])
 ramp=new('ShaderNodeValToRGB')
 for el,f in zip(ramp.color_ramp.elements,[.41,1.43]):el.color=(*[t*f for t in linear(P[k])],1)
 nt.links.new(tex.outputs['Fac'],ramp.inputs[0]);nt.links.new(ramp.outputs[0],bs.inputs[0])
 bump=new('ShaderNodeBump');bump.inputs['Strength'].default_value=.31;bump.inputs['Distance'].default_value=.15
 nt.links.new(tex.outputs['Fac'],bump.inputs['Height']);nt.links.new(bump.outputs[0],bs.inputs['Normal'])
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((-80,-92,95),4.4,(1,.92,.78)),((35,55,33),1.25,(.55,.72,1))]:
 b.ops.object.light_add(type='SUN',location=xyz);o=b.context.object;o.data.energy=power;o.data.angle=.13;o.data.color=c;aim(o,(0,0,0))
for p,k,power in [((48,-139,-92),(1,.42,.12),1250)]:
 b.ops.object.light_add(type='POINT',location=p);o=b.context.object;o.data.energy=power;o.data.color=k;o.data.shadow_soft_size=6
sc.world=b.data.worlds.new('Morning');sc.world.color=(.43,.64,.96)
# Lekka mgła zatrzymana w obrębie kotliny.
b.ops.mesh.primitive_cube_add(size=2,location=(0,0,-43));mist=b.context.object;mist.name='Mist_preview';mist.scale=(315,370,240);mist.display_type='WIRE'
m=b.data.materials.new('Mist');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');fog=nt.nodes.new('ShaderNodeVolumeScatter');fog.inputs['Density'].default_value=.00060;fog.inputs['Color'].default_value=(.38,.68,.94,1);nt.links.new(fog.outputs[0],out.inputs['Volume']);mist.data.materials.append(m)
sc.render.engine='CYCLES';sc.cycles.samples=7;sc.cycles.use_denoising=True;sc.cycles.max_bounces=3;sc.cycles.volume_bounces=1
sc.render.resolution_x=1440;sc.render.resolution_y=900;sc.render.resolution_percentage=100
sc.view_settings.look='AgX - Medium High Contrast'
cams=[]
for name,loc,at,lens in [('Panorama',(47,-355,210),(0,-69,-38),32),('Descent',(-9,-5,6),(44,-29,-12),23),('Bend',(66,-56,-19),(-14,-82,-53),25),('CampView',(28,-132,-88),(54,-136,-93),26),('Overlook',(93,-55,39),(11,-64,-41),34),('Plan',(0,-68,270),(0,-68,-35),0)]:
 b.ops.object.camera_add(location=loc);cam=b.context.object;cam.name=name;aim(cam,at);cams.append(cam)
 if lens:cam.data.lens=lens
 else:cam.data.type='ORTHO';cam.data.ortho_scale=315
sc.camera=cams[0]
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.overlay.show_overlays=False;a.spaces.active.shading.color_type='MATERIAL'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(root/'Brink.blend'))
for cam in cams:
 mist.hide_render=False
 fog.inputs['Density'].default_value=.00060 if cam.name=='Panorama' else .0016
 sc.camera=cam;mist.hide_render=cam.name=='Plan'
 sc.render.filepath=str(root/(cam.name+'.png'));b.ops.render.render(write_still=True)

