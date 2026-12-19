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
P.update(pine='253832',deep='1c2a2a',leaf='354734',mint='485538',wood='654331',beam='352622',edge='ae8750',jade='96976e',red='6b3027',scarlet='743e31',cloth='9d8867',blue='3e474d',straw='917048',fern='797642',rope='99734c',rust='713e28',soil='70503d',under='3e4737')
def linear(h):return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4]]
mats={}
for k,h in P.items():
 m=b.data.materials.new(k);m.use_nodes=True;col=(*linear(h),1);m.diffuse_color=col;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=col
 bs.inputs['Roughness'].default_value=.96;bs.inputs['Specular IOR Level'].default_value=.06
 if k in ['lamp','jade','foam','gold','sky']:
  bs.inputs['Emission Color'].default_value=col;bs.inputs['Emission Strength'].default_value={'lamp':1.8,'jade':2,'foam':.4,'gold':.65,'sky':.65}[k]
 mats[k]=m
# Kolor bazowy i mnożnik są obsługiwane także przez glTF.
tiles={}
for filename,keys,span in [('forrest_ground_03','sand dirt dust',13),('brown_mud_02','soil',9),('rock_face','rock shade',26),('mossy_rock','shelf under',17),('bark_brown_02','bark oak wood',9)]:
 im=b.data.images.load(str(root.parent/'Mapa_V4'/'textures'/(filename+'.jpg')));im.pack()
 for k in keys.split():
  tiles[k]=span*(.77 if k in ['dirt','shade','under'] else 1)
  nt=mats[k].node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im
  mult=nt.nodes.new('ShaderNodeMix');mult.data_type='RGBA';mult.blend_type='MULTIPLY';mult.inputs[0].default_value=1
  tex.location=(-730,270);mult.location=(-420,270)
  mult.inputs[7].default_value=(*dict(rock=(.34,.66,.97),shade=(.24,.5,.77),shelf=(.62,.73,.68),under=(.32,.48,.28),soil=(.6,.89,.54),dirt=(.83,.85,.82),wood=(.95,.61,.41),oak=(.68,.42,.29)).get(k,(1,1,1)),1)
  nt.links.new(tex.outputs['Color'],mult.inputs[6]);nt.links.new(mult.outputs[2],nt.nodes.get('Principled BSDF').inputs['Base Color'])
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
 # Sucha półka pod wyciągarką poza pasem ruchu.
 if x>77 and abs(y+41)<11:
  h+=(-26.26-h)*smooth((x-77)/3)*smooth((93-x)/5)*smooth((10-abs(y+41))/5)
 return h
group='Hillside'
verts=[];faces=[];ks=[];delta=[];cuts={}
nx=241;ny=227
def width(x,y):
 return 4.05+1.65*field(x,y,17)+.95*field(x,y,4)+.48*field(x,y,1.8)
# Wspólny wierzchołek na przecięciu krawędzi z granicą traktu.
def split(a,b):
 a,b=sorted((a,b))
 if (a,b) not in cuts:
  f=min(.98,max(.02,delta[a]/(delta[a]-delta[b])))
  cuts[a,b]=len(verts);verts.append(verts[a].lerp(verts[b],f))
 return cuts[a,b]
for j in range(ny):
 for i in range(nx):
  x=-150+i*1.25;y=-211+j*1.25
  verts.append(V((x,y,land(x,y))))
  delta.append(trail(x,y)[0]-width(x,y))
for j in range(1,ny):
 for i in range(1,nx):
  a=j*nx+i
  for f in [(a-nx-1,a-nx,a),(a-nx-1,a,a-1)]:
   u,v,w=[verts[k] for k in f];x,y,h=(u+v+w)/3
   s=(v-u).cross(w-u).normalized().z
   k='under' if field(x,y,16)>.12 else 'soil'
   if s<.80:k='rock' if field(x,y,15)<.17 else 'shelf'
   if s<.49:k='shade'
   if -75<x<-15 and -22<y<24 or (x-49)**2+(y+134)**2<94:k='dirt'
   road='sand' if field(x,y,12)>-.15 else 'dirt'
   inside=[delta[l]<0 for l in f]
   if all(inside) or not any(inside):
    faces.append(f);ks.append(road if inside[0] else k);continue
   for side,mat in [(True,road),(False,k)]:
    poly=[]
    for n,l in enumerate(f):
     if inside[n]!=inside[n-1]:poly.append(split(f[n-1],l))
     if inside[n]==side:poly.append(l)
    for n in range(2,len(poly)):
     faces.append((poly[0],poly[n-1],poly[n]));ks.append(mat)
geo(verts,faces,'grass');groups[group][2][:]=ks
def fir(x,y,z,h,near):
 base=V((x,y,z));axis=V((R(-.096,.096),R(-.08,.08),1))*h
 rod(base-V((0,0,4)),base+axis,h*.024,.06,'bark',7)
 low=R(.23,.52);bias=R(0,6.28)
 for j in range(5):
  a=bias+j*1.257
  rod(base+axis*.14,base+V((cos(a)*h*.075,sin(a)*h*.075,-1.7)),h*.019,.08,'bark',5)
  p=base+axis*(low-.08*j/5)
  rod(p,p+V((cos(a),sin(a),-.4))*h*.08,.17,.028,'bark',4)
 n=39 if near else 23
 for j in range(n):
  t=j/n;a=bias+j*2.4+R(-.32,.32);u=V((cos(a),sin(a),0));w=V((-u.y,u.x,0))
  p=base+axis*(low+t*(1-low));r=h*(.17-.144*t)*R(.68,1.18)*(1+.19*sin(a+bias))
  tip=p+u*r-V((0,0,r*R(.12,.55)))
  mid=p+u*r*.52;v=[p+V((0,0,r*.58)),p-w*r*.25,mid-w*r*.34,tip,mid+w*r*.34,p+w*r*.25,mid-V((0,0,r*.22))]
  geo(v,[(0,i,1+i%5) for i in range(1,6)]+[(6,1+i%5,i) for i in range(1,6)],pick(['pine','deep','leaf'] if t<.69 else ['mint','leaf','pine']))
group='Stone'
for i in range(460):
 x=R(-124,124);y=R(-165,44);d,_=trail(x,y)
 if (x<-10 and y>-29) or d<9 or (x-49)**2+(y+134)**2<350 or math.hypot(x-83,y+41)<12:continue
 r=min((d-5.8)*.72,R(2,14));z=land(x,y)-r*.48
 a=field(x,y,41)*1.6;tilt=field(x,y,37)*.49
 for j in range(rng.randint(2,5)):
  h=r*R(.24,.62);m=Matrix.Rotation(a,3,'Z')@Matrix.Rotation(tilt,3,'Y')
  start=len(groups.get(group,[[]])[0]);blob((0,0,0),(r*R(.81,1.08),r*.62,h),pick(['rock','shade','shelf']),6)
  vs=groups[group][0]
  for l in range(start,len(vs)):vs[l]=V((x,y,z))+m@vs[l]
  z+=h*.87;r*=R(.77,1.03)
group='Forest'
for i in range(320):
 x=R(-133,133);y=R(-158,47);d,_=trail(x,y)
 if (x<-10 and y>-26 and x>-82 and y<29) or d<11 or (x-49)**2+(y+134)**2<490 or math.hypot(x-83,y+41)<15:continue
 if abs(x)<75 and -147<y<-26 and R(0,1)<.68:continue
 z=land(x,y);fir(x,y,z,R(14,35) if abs(x)<82 else R(17,48),abs(x)<85)
group='Verge'
for i in range(2200):
 p=pick(path[70:-5]);x=p.x+R(-10,10);y=p.y+R(-10,10);d,_=trail(x,y)
 if d<max(4.2,width(x,y)+.1) or d>10 or field(x,y,6)<-.16:continue
 z=land(x,y)
 if i%3==0:
  r=R(.35,1.5);blob((x,y,z-.19),(r,r*.76,r*.65),'shelf',5)
 else:
  for j in range(7):
   u=x+R(-.5,.5);v=y+R(-.5,.5)
   geo([(u-.17,v,z-.35),(u+.17,v+.12,z-.35),(u+R(-.54,.54),v+R(-.6,.6),z+R(.3,1.54))],[(0,1,2)],pick(['fern','grass','straw']))
group='Markers'
for j in [102,335,512]:
 p=path[j];a=(path[j+1]-p).normalized();r=V((a.y,-a.x,0)).normalized()
 x,y,_=p+r*5.45;beacon(x,y,land(x,y)-.65)
group='OldWinch'
X,Y=83,-41
Z=trail(X,Y)[1]
def W(x,y,z):return V((X+x,Y+y,Z+z))
for i in range(10):
 x=i*.87-3.9
 box(W(x,0,0),(.84,9+R(-.3,.3),.42),pick(['oak','wood','beam']))
for s in [-1,1]:
 for t in [-1,1]:
  box(W(s*3,t*3,-6),(.72,.72,12),'beam')
  line(W(s*3,t*3,.3),W(s*2.35,0,4.6),.54,'oak')
 box(W(s*2.35,0,4.85),(.82,.83,.31),'iron')
 box(W(s*2.35,0,2.4),(.7,.74,4.7),'beam')
 rod(W(s*1.85,0,3.8),W(s*2.08,0,3.8),1.68,1.68,'rust',16)
 for i in range(8):
  a=i*pi/4
  rod(W(s*2.07,1.41*cos(a),3.8+1.41*sin(a)),W(s*2.16,1.41*cos(a),3.8+1.41*sin(a)),.105,.105,'iron',6)
rod(W(-3,0,3.8),W(3.8,0,3.8),.37,.37,'iron')
for j in range(19):
 x=-1.8+j*.19;rod(W(x,0,3.8),W(x+.174,0,3.8),1.08,1.08,'rope',16)
def wheel(a,r):return W(3.29,r*cos(a),3.8+r*sin(a))
for i in range(24):
 a=i*pi/12;line(wheel(a,2.57),wheel(a+pi/12,2.57),.22,'iron')
 if i%3==0:line(wheel(a,0),wheel(a,2.8),.2,'oak')
box(W(0,0,6.7),(6.1,.69,.66),'beam')
for x in [-2.35,2.35]:box(W(x,0,5.55),(.6,.62,2.1),'oak')
beacon(X-3.1,Y+3.7,Z+.2)
rod(W(0,0,4.87),W(0,-4,1.1),.115,.115,'rope')
rod(W(0,-4,1.1),W(0,-5,-5),.115,.115,'rope')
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
  blob((x,y,z-86),(R(34,61),R(35,60),R(94,149)),pick(['blue','blue','shade']),7)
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
# Brama z przeciwwagą i dwiema bocznymi galeriami.
group='CounterweightGate'
angle=-.287
base=trail(16,-12.3)[1]
def gate(u,v,z):return V((16,-12.3,base))+Matrix.Rotation(angle,3,'Z')@V((v,u,z))
def block(u,v,z,w,d,h,k):box(gate(u,v,z),(d,w,h),k,angle)
for s in [-1,1]:
 for j in range(2):
  u=s*10.6;v=j*6-3
  block(u,v,-4,5,5,13,'shade')
  for i in range(8):block(u,v,3.8+i*2.15,4.4+R(-.12,.12),4.45,2.13,pick(['rock','rock','shelf']))
  for z,w in [(2.6,5.6),(5,4.9),(16,4.8),(20,5.6)]:block(u,v,z,w,w,.67,'blue')
  block(u,v,23,2.3,2.4,6,'oak')
  line(gate(u,v,12),gate(s*3,v,20),1.25,'oak')
  block(s*7.9,v,7.9,.8,1,2.6,'lamp')
  for z in [6.45,9.3]:block(s*7.9,v,z,1.5,1.65,.4,'iron')
  for z in [7.2,8.5]:block(s*7.9,v,z,.92,1.14,.14,'iron')
  block(u,v*1.83,12,2.8,.22,10,'red')
  for z in [8,8.5,16]:block(u,v*1.88,z,2.85,.1,.18,'brass')
  for k in [-1,1]:line(gate(u,v*1.9,10),gate(u+k*1.1,v*1.9,12.5),.19,'edge')
 for j in range(5):
  for i in range(4):
   block(s*(16+i*6+j%2),0,-9+j*4,5.95,6,3.98,'shade' if i%2 else 'rock')
 for i in range(11):
  block(s*16,6+i*1.55,-6+i*.48,6,1.57,13,'shelf')
for v in [-3,3]:
 for z in [19,21,25]:block(0,v,z,30,1.5,1.25,'oak')
 for u in range(-14,15,2):block(u,v,23,.46,.54,4,'beam')
 for i in range(32):
  a=i*pi/16
  def dial(a):return gate(3.9*cos(a),v*1.45,21+3.9*sin(a))
  line(dial(a),dial(a+pi/16),.54,'brass')
  if i%4==0:line(dial(a),gate(0,v*1.45,21),.25,'edge')
 block(0,v*1.47,21,1.45,.8,1.45,'lamp')
for i in range(-8,9):block(i*1.9,0,26-abs(i)*.08,1.94,12,.87,'roof')
for u in [-3,3]:
 rod(gate(u,0,20),gate(u,0,15),.14,.14,'iron')
 block(u,0,14.4,1.5,1.5,2.4,'brass')
# Tarasy urwiska. Duże, łamane płaszczyzny obramowują dolne zakosy.
group='Escarpment'
for x,y,n in [(-49,-42,6),(-16,-42,4),(43,-94,4),(-36,-145,4),(99,-60,5),(-110,-80,6)]:
 for i in range(n):
  X=x+i*8;Y=y+R(-4,4);z=land(X,Y)
  if trail(X,Y)[0]<15:continue
  top=z+R(6,23)
  for j in range(4):
   box((X,Y,top-j*9-5),(R(9,14),R(10,17),10.2),pick(['rock','shade']),R(-.26,.26))
  box((X,Y,top),(12,14,1.2),'under',.13)
# Wielki cis nad przełęczą
group='Yew'
for x,y,h in [(40,6,72),(-58,-31,62),(97,-80,87),(-99,-119,79)]:
 z=land(x,y)-5
 rod((x,y,z),(x+4,y,z+h),6.2,2,'bark',9)
 for i in range(8):
  a=i*2.4;d=R(10,20);p=(x+cos(a)*d,y+sin(a)*d,z+h*(.62+.05*i))
  rod((x+3,y,z+h*(.4+i*.045)),p,2.4,.8,'oak',6)
  for j in range(3):box((p[0]+R(-5,5),p[1]+R(-5,5),p[2]+j*3),(R(12,21),R(11,19),R(4,8)),pick(['deep','pine','leaf']),a)
  rod((x,y,z+10),(x+cos(a)*9,y+sin(a)*9,z-2),3,.7,'bark',6)
# Skala sceny 1 jednostka = 0,28 metra.
sc.unit_settings.system='METRIC';sc.unit_settings.scale_length=.28
objects={}
for name,(verts,faces,colors) in groups.items():
 mesh=b.data.meshes.new(name);mesh.from_pydata(verts,[],faces);assert not mesh.validate()
 ks=list(dict.fromkeys(colors))
 for k in ks:mesh.materials.append(mats[k])
 for p,k in zip(mesh.polygons,colors):p.material_index=ks.index(k)
 mesh.update()
 uv=mesh.uv_layers.new(name='UVMap')
 for poly in mesh.polygons:
  scale=tiles.get(ks[poly.material_index],12)
  i,j=[(1,2),(0,2),(0,1)][max(range(3),key=lambda i:abs(poly.normal[i]))]
  for idx in poly.loop_indices:
   co=mesh.vertices[mesh.loops[idx].vertex_index].co
   uv.data[idx].uv=(co[i]/scale,co[j]/scale)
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
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((-80,-92,95),2.25,(1,.77,.53)),((35,55,33),1.4,(.45,.7,1))]:
 b.ops.object.light_add(type='SUN',location=xyz);o=b.context.object;o.data.energy=power;o.data.angle=.13;o.data.color=c;aim(o,(0,0,0))
for p,k,power in [((39,-14,19),(.24,.56,1),14500),((-4,-9,16),(.38,.68,1),7200)]+[(gate(u,v,8),(1,.38,.095),1400) for u in [-6,6] for v in [-4,4]]+[((48,-139,-92),(1,.42,.12),1250),((79,-38,-22),(1,.42,.13),960)]:
 b.ops.object.light_add(type='POINT',location=p);o=b.context.object;o.data.energy=power;o.data.color=k;o.data.shadow_soft_size=6
sc.world=b.data.worlds.new('Morning');sc.world.color=(.13,.21,.34)
# Lekka mgła zatrzymana w obrębie kotliny.
b.ops.mesh.primitive_cube_add(size=2,location=(0,0,-43));mist=b.context.object;mist.name='Mist_preview';mist.scale=(315,370,240);mist.display_type='WIRE'
m=b.data.materials.new('Mist');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');fog=nt.nodes.new('ShaderNodeVolumeScatter');fog.inputs['Density'].default_value=.00060;fog.inputs['Color'].default_value=(.49,.61,.72,1);nt.links.new(fog.outputs[0],out.inputs['Volume']);mist.data.materials.append(m)
sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=True;sc.cycles.max_bounces=3;sc.cycles.volume_bounces=1
sc.render.resolution_x=1440;sc.render.resolution_y=900;sc.render.resolution_percentage=100
sc.view_settings.exposure=.48;sc.view_settings.look='AgX - Medium High Contrast'
cams=[]
for name,loc,at,lens in [('Pass',(45,-21,-10),(14,-11,4),21),('Panorama',(47,-355,210),(0,-69,-38),32),('Descent',(-9,-5,6),(44,-29,-12),23),('Winch',(73,-56,-21),(82,-41,-23),29),('Bend',(66,-56,-19),(-14,-82,-53),25),('CampView',(28,-132,-88),(54,-136,-93),26),('Overlook',(93,-55,39),(11,-64,-41),34),('Plan',(0,-68,270),(0,-68,-35),0)]:
 b.ops.object.camera_add(location=loc);cam=b.context.object;cam.name=name;aim(cam,at);cams.append(cam)
 if lens:cam.data.lens=lens
 else:cam.data.type='ORTHO';cam.data.ortho_scale=315
sc.camera=cams[0]
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.overlay.show_overlays=False;a.spaces.active.shading.color_type='MATERIAL'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(compress=True,filepath=str(root/'Brink.blend'))
for cam in cams[:3]:
 mist.hide_render=False
 fog.inputs['Density'].default_value=.00060 if cam.name=='Panorama' else .0026
 sc.camera=cam;mist.hide_render=cam.name=='Plan'
 sc.render.filepath=str(root/(cam.name+'.png'));b.ops.render.render(write_still=True)

